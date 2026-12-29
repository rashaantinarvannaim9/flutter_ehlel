import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../models/discover_models.dart';
import '../state/story_models.dart';

/// Хэрэглэгчийн нэр (@username) өөр хүнд бүртгэлтэй
class UsernameTaken implements Exception {}

/// AI хариулж чадсангүй. [code] нь 'ai_<code>' орчуулгын түлхүүр болно.
class AiFailure implements Exception {
  const AiFailure(this.code);

  final String code;
}

class CloudProfile {
  const CloudProfile({
    required this.id,
    required this.nickname,
    required this.username,
    required this.bio,
    required this.favoriteBook,
    required this.photoPath,
  });

  final String id;
  final String nickname;
  final String username;
  final String bio;
  final String favoriteBook;
  final String? photoPath;
}

class StoryStats {
  const StoryStats({required this.likes, required this.ratings, required this.average});

  final int likes;
  final int ratings;
  final double average;
}

/// Нэвтэрсэн хэрэглэгчийн серверээс авсан бүх зүйл
class CloudSnapshot {
  const CloudSnapshot({
    required this.profile,
    required this.ownStories,
    required this.published,
    required this.likes,
    required this.ratings,
    required this.works,
    required this.stats,
  });

  final CloudProfile profile;
  final List<UserStory> ownStories;

  /// Бусад хүний нийтэлсэн зохиол, шинэ нь эхэндээ
  final List<StoryItem> published;
  final List<String> likes;
  final Map<String, int> ratings;
  final List<String> works;
  final Map<String, StoryStats> stats;
}

/// Supabase-тэй харилцах цорын ганц газар
class Cloud {
  Cloud._(this._client);

  /// Тохиргоо хоосон бол null: апп сервергүй ажиллана.
  static Future<Cloud?> start() async {
    if (supabaseUrl.isEmpty || supabaseKey.isEmpty) return null;
    if (supabaseKey.startsWith('sb_secret_')) {
      throw StateError('supabase_config.dart: нууц түлхүүр биш, publishable түлхүүр тавина уу.');
    }
    final supabase = await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseKey,
      // PKCE үед и-мэйл дэх холбоос зөвхөн хүсэлт илгээсэн browser дээр ажилладаг.
      // Хүмүүс и-мэйлээ өөр газраас нээдэг тул implicit.
      authOptions: const FlutterAuthClientOptions(authFlowType: AuthFlowType.implicit),
    );
    return Cloud._(supabase.client);
  }

  final SupabaseClient _client;

  static const _author = 'author:profiles!author_id(id,nickname,photo_path)';
  String get _listColumns =>
      'id,title,genre,excerpt,words,cover,$_author${_hasBooks ? ',book_id,part,chapter' : ''}';

  /// Серверт бүлэг, дагах, мэдэгдэл нэмэгдсэн үү (supabase/schema.sql-ийг дахин ажиллуулсан эсэх)
  bool get hasBooks => _hasBooks;
  bool _hasBooks = true;

  /// Багана хараахан байхгүй бол бүлэггүйгээр дахин оролдоно.
  Future<T> _withBooks<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PostgrestException catch (error) {
      if (error.code != '42703' && error.code != 'PGRST204') rethrow;
      _hasBooks = false;
      return action();
    }
  }

  static const _publishedLimit = 200;

  // --- Бүртгэл -------------------------------------------------------------

  Stream<AuthState> get authChanges => _client.auth.onAuthStateChange;
  String? get userId => _client.auth.currentUser?.id;

  /// И-мэйл дэх холбоосоор буцаж ирэх хаяг: апп байрлаж буй хавтас (GitHub Pages дээр /flutter_ehlel/)
  String? get _redirect => kIsWeb ? Uri.base.resolve('.').toString() : null;

  /// false бол и-мэйлээ баталгаажуулах шаардлагатай.
  Future<bool> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'name': name},
      emailRedirectTo: _redirect,
    );
    // Бүртгэлтэй и-мэйл бол Supabase хоосон identities буцаадаг.
    if (response.session == null && (response.user?.identities?.isEmpty ?? false)) {
      throw const AuthException('exists', code: 'user_already_exists');
    }
    return response.session != null;
  }

  Future<void> signIn({required String email, required String password}) =>
      _client.auth.signInWithPassword(email: email, password: password);

  Future<void> sendPasswordReset(String email) =>
      _client.auth.resetPasswordForEmail(email, redirectTo: _redirect);

  Future<void> setPassword(String password) =>
      _client.auth.updateUser(UserAttributes(password: password));

  /// Зөвхөн энэ төхөөрөмжөөс гарна.
  Future<void> signOut() => _client.auth.signOut(scope: SignOutScope.local);

  // --- Бүгдийг татах ---------------------------------------------------------

  Future<CloudSnapshot> fetchAll(String uid) async {
    final (profile, own, others, likes, ratings, works, stats) = await (
      fetchProfile(uid),
      _withBooks(
        () async => await _client
            .from('stories')
            .select(
              'id,title,body,delta,genre,published,updated_at,cover${_hasBooks ? ',book_id,part,chapter' : ''}',
            )
            .eq('author_id', uid),
      ),
      _withBooks(
        () async => await _client
            .from('stories')
            .select(_listColumns)
            .eq('published', true)
            .not('author_id', 'is', null)
            .neq('author_id', uid)
            .order('updated_at', ascending: false)
            .limit(_publishedLimit),
      ),
      _client.from('likes').select('story_id'),
      _client.from('ratings').select('story_id,stars'),
      _client
          .from('profile_works')
          .select('story_id')
          .eq('user_id', uid)
          .order('created_at', ascending: false),
      fetchStats(),
    ).wait;

    final published = others.map(_storyItem).toList();
    final likeIds = [for (final row in likes) row['story_id'] as String];
    final workIds = [for (final row in works) row['story_id'] as String];

    // Like дарсан, профайлдаа тавьсан хуучин зохиолууд жагсаалтад багтаагүй байж болно.
    final known = {
      for (final story in published) story.id,
      for (final row in own) row['id'],
      for (final story in DiscoverSampleData.allStories) story.id,
    };
    final missing = {...likeIds, ...workIds}.difference(known).cast<String>().toList();
    if (missing.isNotEmpty) {
      final rows = await _client
          .from('stories')
          .select(_listColumns)
          .inFilter('id', missing.take(100).toList())
          .not('author_id', 'is', null);
      published.addAll(rows.map(_storyItem));
    }

    return CloudSnapshot(
      profile: profile,
      ownStories: [
        for (final row in own)
          UserStory(
            id: row['id'] as String,
            title: row['title'] as String,
            body: row['body'] as String,
            delta: row['delta'] as String?,
            cover: row['cover'] as String?,
            bookId: row['book_id'] as String?,
            part: row['part'] as int? ?? 1,
            chapter: row['chapter'] as String? ?? '',
            genre: knownGenre(row['genre']),
            published: row['published'] as bool,
            updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
          ),
      ],
      published: published,
      likes: likeIds,
      ratings: {for (final row in ratings) row['story_id'] as String: row['stars'] as int},
      works: workIds,
      stats: stats,
    );
  }

  // --- Профайл ---------------------------------------------------------------

  Future<CloudProfile> fetchProfile(String id) async {
    final row = await _client
        .from('profiles')
        .select('id,nickname,username,bio,favorite_book,photo_path')
        .eq('id', id)
        .single();
    return CloudProfile(
      id: id,
      nickname: row['nickname'] as String,
      username: row['username'] as String? ?? '',
      bio: row['bio'] as String,
      favoriteBook: row['favorite_book'] as String,
      photoPath: row['photo_path'] as String?,
    );
  }

  Future<void> saveProfile(CloudProfile profile) async {
    try {
      await _client
          .from('profiles')
          .update({
            'nickname': profile.nickname,
            'username': profile.username.isEmpty ? null : profile.username,
            'bio': profile.bio,
            'favorite_book': profile.favoriteBook,
            'photo_path': profile.photoPath,
          })
          .eq('id', profile.id);
    } on PostgrestException catch (error) {
      if (error.code == '23505') throw UsernameTaken();
      rethrow;
    }
  }

  StorageFileApi get _avatars => _client.storage.from('avatars');

  String? photoUrl(String? path) => path == null ? null : _avatars.getPublicUrl(path);

  Future<String> uploadPhoto(String uid, Uint8List bytes) => _upload(_avatars, uid, bytes);

  static Future<String> _upload(StorageFileApi bucket, String uid, Uint8List bytes) async {
    final (extension, type) = switch (bytes) {
      [0x89, 0x50, ...] => ('png', 'image/png'),
      [0x47, 0x49, ...] => ('gif', 'image/gif'),
      [0x52, 0x49, ...] => ('webp', 'image/webp'),
      _ => ('jpg', 'image/jpeg'),
    };
    // Нэр нь шинэ байснаар browser хуучин зургийг санахгүй.
    final path = '$uid/${DateTime.now().millisecondsSinceEpoch}.$extension';
    await bucket.uploadBinary(path, bytes, fileOptions: FileOptions(contentType: type));
    return path;
  }

  Future<Uint8List> downloadPhoto(String path) => _avatars.download(path);
  Future<void> deletePhoto(String path) => _avatars.remove([path]);

  /// Өөр хүний профайл: мэдээлэл, дуртай зохиол, нийтэлсэн зохиол
  Future<({CloudProfile profile, List<StoryItem> works, List<StoryItem> stories, int followers})>
  publicProfile(String id) async {
    final (profile, works, stories, followers) = await (
      fetchProfile(id),
      _withBooks(
        () async => await _client
            .from('profile_works')
            .select('story:stories($_listColumns)')
            .eq('user_id', id)
            .order('created_at', ascending: false),
      ),
      _withBooks(
        () async => await _client
            .from('stories')
            .select(_listColumns)
            .eq('author_id', id)
            .eq('published', true)
            .order('updated_at', ascending: false)
            .limit(_publishedLimit),
      ),
      _hasBooks ? followerCount(id) : Future.value(0),
    ).wait;
    final samples = {for (final story in DiscoverSampleData.allStories) story.id: story};
    return (
      profile: profile,
      works: [
        for (final row in works)
          if (row['story'] case final Map<String, dynamic> story)
            // Аппаас хасагдсан жишээ номд зохиогч байхгүй тул алгасна.
            if (samples[story['id']] ?? (story['author'] == null ? null : _storyItem(story))
                case final item?)
              item,
      ],
      stories: groupBooks(stories.map(_storyItem)),
      followers: followers,
    );
  }

  // --- Зохиол ----------------------------------------------------------------

  StoryItem _storyItem(Map<String, dynamic> row) {
    final author = row['author'] as Map<String, dynamic>?;
    return StoryItem(
      id: row['id'] as String,
      title: row['title'] as String,
      description: row['excerpt'] as String,
      coverImageUrl: switch (row['cover'] as String?) {
        null => '',
        final cover when cover.startsWith('art:') => cover,
        final cover => coverUrl(cover),
      },
      authorId: author?['id'] as String?,
      authorName: author?['nickname'] as String? ?? '',
      authorAvatarUrl: photoUrl(author?['photo_path'] as String?) ?? '',
      genre: knownGenre(row['genre']),
      rating: 0,
      readTimeMinutes: readingMinutes(row['words'] as int),
      bookId: row['book_id'] as String?,
      part: row['part'] as int? ?? 1,
      chapter: row['chapter'] as String? ?? '',
    );
  }

  Future<({String body, String? delta})> storyText(String id) async {
    final row = await _client.from('stories').select('body,delta').eq('id', id).single();
    return (body: row['body'] as String, delta: row['delta'] as String?);
  }

  Future<void> saveStory(String uid, UserStory story) => _withBooks(
    () async => await _client.from('stories').upsert({
      'id': story.id,
      'author_id': uid,
      'title': story.title,
      // Postgres тэг тэмдэгтийг хүлээж авдаггүй.
      'body': story.body.replaceAll('\x00', ''),
      'delta': story.delta?.replaceAll(r'\u0000', ''),
      'genre': story.genre,
      'published': story.published,
      'updated_at': story.updatedAt.toUtc().toIso8601String(),
      'cover': story.cover,
      if (_hasBooks) ...{
        'book_id': story.bookId,
        'part': story.part,
        'chapter': story.chapter.isEmpty ? null : story.chapter,
      },
    }),
  );

  StorageFileApi get _covers => _client.storage.from('covers');

  String coverUrl(String path) => _covers.getPublicUrl(path);
  Future<String> uploadCover(String uid, Uint8List bytes) => _upload(_covers, uid, bytes);
  Future<void> deleteCover(String path) => _covers.remove([path]);

  // --- AI ----------------------------------------------------------------------

  /// supabase/functions/ai. Түлхүүр нь зөвхөн тэнд байна.
  Future<String> askAi(String tool, String text) async {
    try {
      final response = await _client.functions.invoke('ai', body: {'tool': tool, 'text': text});
      return (response.data as Map<String, dynamic>)['text'] as String;
    } on FunctionException catch (error) {
      final details = error.details;
      final code = details is Map ? details['error'] : null;
      debugPrint('AI: ${error.status} $code');
      const known = {
        'not_ready',
        'sign_in',
        'user_limit',
        'app_limit',
        'too_long',
        'busy',
        'refused',
      };
      if (known.contains(code)) throw AiFailure(code as String);
      throw AiFailure(switch (error.status) {
        401 => 'sign_in',
        404 => 'not_ready',
        _ => 'failed',
      });
    } catch (error) {
      debugPrint('AI: $error');
      throw const AiFailure('failed');
    }
  }

  /// Нийтлэгдсэн нэг зохиол. Устсан, эсвэл ноорог болсон бол null.
  Future<StoryItem?> storyItem(String id) async {
    final row = await _withBooks(
      () async => await _client
          .from('stories')
          .select(_listColumns)
          .eq('id', id)
          .eq('published', true)
          .not('author_id', 'is', null)
          .maybeSingle(),
    );
    return row == null ? null : _storyItem(row);
  }

  /// Номын нийтлэгдсэн бүлгүүд дарааллаараа
  Future<List<StoryItem>> bookParts(String authorId, String bookId) async {
    final rows = await _client
        .from('stories')
        .select(_listColumns)
        .eq('author_id', authorId)
        .eq('book_id', bookId)
        .eq('published', true)
        .order('part', ascending: true)
        .limit(500);
    return rows.map(_storyItem).toList();
  }

  /// Нэвтрээгүй хүн холбоосоор унших
  Future<SharedStory?> sharedStory(String id) async {
    final rows = await _client.rpc<List<dynamic>>('shared_story', params: {'story': id});
    if (rows.isEmpty) return null;
    final row = rows.first as Map<String, dynamic>;
    return SharedStory(
      title: row['title'] as String,
      authorName: row['author_name'] as String,
      genre: knownGenre(row['genre']),
      body: row['body'] as String,
      delta: row['delta'] as String?,
      inBook: row['in_book'] as bool,
      part: row['part'] as int,
      chapter: row['chapter'] as String? ?? '',
    );
  }

  // --- Дагах, мэдэгдэл -----------------------------------------------------------

  Future<List<Person>> fetchFollowing(String uid) async {
    final rows = await _client
        .from('follows')
        .select('author:profiles!author_id(id,nickname,photo_path)')
        .eq('follower_id', uid)
        .order('created_at', ascending: false);
    return [
      for (final row in rows)
        if (row['author'] case final Map<String, dynamic> author)
          Person(
            id: author['id'] as String,
            name: author['nickname'] as String,
            photoUrl: photoUrl(author['photo_path'] as String?),
          ),
    ];
  }

  Future<void> setFollow(String uid, String authorId, bool on) async {
    if (on) {
      await _client.from('follows').upsert({
        'follower_id': uid,
        'author_id': authorId,
      }, ignoreDuplicates: true);
    } else {
      await _client.from('follows').delete().eq('follower_id', uid).eq('author_id', authorId);
    }
  }

  Future<int> followerCount(String authorId) =>
      _client.rpc<int>('follower_count', params: {'author': authorId});

  Future<List<AppNotice>> fetchNotices() async {
    final rows = await _client.rpc<List<dynamic>>('my_notifications');
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        AppNotice(
          kind: row['kind'] as String,
          total: row['total'] as int,
          at: DateTime.parse(row['at'] as String),
          unread: row['unread'] as bool,
          storyId: row['story_id'] as String?,
          title: row['title'] as String? ?? '',
          part: row['in_book'] == true ? row['part'] as int : null,
          actorId: row['actor_id'] as String?,
          actorName: row['actor_name'] as String?,
          actorPhotoUrl: photoUrl(row['actor_photo'] as String?),
          comment: row['comment'] as String?,
        ),
    ];
  }

  /// [until]-аас хойш ирсэн мэдэгдэл уншаагүй хэвээр үлдэнэ.
  Future<void> markNoticesRead(DateTime until) =>
      _client.rpc<void>('read_notifications', params: {'until': until.toUtc().toIso8601String()});

  Future<void> deleteStory(String id) => _client.from('stories').delete().eq('id', id);

  // --- Like, үнэлгээ, дуртай зохиол ---------------------------------------------

  Future<Map<String, StoryStats>> fetchStats([String? storyId]) async {
    var query = _client.rpc<List<dynamic>>('story_stats');
    if (storyId != null) query = query.eq('story_id', storyId);
    final rows = await query;
    return {
      for (final row in rows)
        row['story_id'] as String: StoryStats(
          likes: row['likes'] as int,
          ratings: row['ratings'] as int,
          average: (row['average'] as num? ?? 0).toDouble(),
        ),
    };
  }

  Future<void> setLike(String uid, String storyId, bool on) => _set('likes', uid, storyId, on);
  Future<void> setWork(String uid, String storyId, bool on) =>
      _set('profile_works', uid, storyId, on);

  Future<void> _set(String table, String uid, String storyId, bool on) async {
    if (on) {
      await _client.from(table).upsert({
        'user_id': uid,
        'story_id': storyId,
      }, ignoreDuplicates: true);
    } else {
      await _client.from(table).delete().eq('user_id', uid).eq('story_id', storyId);
    }
  }

  Future<void> setRating(String uid, String storyId, int stars) async {
    if (stars == 0) {
      await _client.from('ratings').delete().eq('user_id', uid).eq('story_id', storyId);
    } else {
      await _client.from('ratings').upsert({'user_id': uid, 'story_id': storyId, 'stars': stars});
    }
  }

  // --- Сэтгэгдэл ---------------------------------------------------------------

  static const _commentColumns =
      'id,text,created_at,author:profiles!user_id(id,nickname,photo_path)';

  StoryComment _comment(Map<String, dynamic> row) {
    final author = row['author'] as Map<String, dynamic>;
    return StoryComment(
      id: row['id'] as String,
      text: row['text'] as String,
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
      authorId: author['id'] as String,
      authorName: author['nickname'] as String,
      photoUrl: photoUrl(author['photo_path'] as String?),
    );
  }

  Future<List<StoryComment>> fetchComments(String storyId) async {
    final rows = await _client
        .from('comments')
        .select(_commentColumns)
        .eq('story_id', storyId)
        .order('created_at', ascending: false)
        .limit(200);
    return rows.map(_comment).toList();
  }

  Future<StoryComment> addComment(String uid, String storyId, String text) async => _comment(
    await _client
        .from('comments')
        .insert({'user_id': uid, 'story_id': storyId, 'text': text})
        .select(_commentColumns)
        .single(),
  );

  Future<void> deleteComment(String id) => _client.from('comments').delete().eq('id', id);
}
