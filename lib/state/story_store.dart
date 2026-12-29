import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/daily_quotes.dart';
import '../models/discover_models.dart';
import '../services/cloud.dart';
import 'story_models.dart';

export 'story_models.dart';

/// Аппын бүх төлөв.
///
/// [cloud] байхгүй бол бүх зүйл зөвхөн энэ төхөөрөмж дээр хадгалагдана. Байвал түүх, профайл,
/// like, үнэлгээ, сэтгэгдэл серверт хадгалагдаж, энэ төхөөрөмж дээр хэрэглэгч бүрийн хуулбар
/// тусдаа үлдэнэ. Түүхийг эхлээд энд, дараа нь серверт хадгалдаг тул интернэт тасарсан ч
/// бичсэн зүйл алдагдахгүй.
class StoryStore extends ChangeNotifier {
  StoryStore(this._prefs, [this.cloud]) {
    _load();
  }

  final SharedPreferences _prefs;
  final Cloud? cloud;

  /// Нэвтэрсэн хэрэглэгч. Сервергүй үед үргэлж null.
  String? _uid;
  String? get userId => _uid;

  Set<String> _favorites = {};
  Set<String> _bookmarks = {};
  Set<String> _followed = {};
  Set<String> _savedQuotes = {};

  /// Зохиол уншсан өдрүүд: 2026-12-29
  Set<String> _readingDays = {};
  double _fontSize = 18;
  Uint8List? _photo;
  List<UserStory> _userStories = [];
  List<String> _profileWorks = [];
  final Map<String, ReadingPosition> _positions = {};
  final Map<String, int> _ratings = {};
  final Map<String, List<StoryComment>> _comments = {};

  // Серверээс ирсэн, эсвэл серверт очоогүй зүйлс
  List<StoryItem> _published = [];
  List<Person> _following = [];
  List<AppNotice> _notices = [];
  Map<String, StoryStats> _stats = {};
  Set<String> _unsent = {};
  Set<String> _unsentDeletes = {};
  Timer? _pushTimer;
  Future<void>? _pushing;
  bool _pushFailed = false;
  DateTime? _refreshedAt;

  /// Серверээс татаж эхэлснээс хойш энд зассан, устгасан түүхүүд
  final Set<String> _touched = {};

  final _errors = StreamController<String>.broadcast();

  /// Дэлгэц дээр харуулах алдааны орчуулгын түлхүүрүүд
  Stream<String> get errors => _errors.stream;

  /// Хэрэглэгч бүрийн өгөгдөл тусдаа нэрээр хадгалагдана.
  String _key(String name) => _uid == null ? name : '$_uid/$name';

  // --- Ачаалах, нэвтрэх ---------------------------------------------------------

  void _load() {
    _favorites = (_prefs.getStringList(_key('favorites')) ?? []).toSet();
    _bookmarks = (_prefs.getStringList(_key('bookmarks')) ?? []).toSet();
    _followed = (_prefs.getStringList(_key('followed_authors')) ?? []).toSet();
    _savedQuotes = (_prefs.getStringList(_key('saved_quotes')) ?? []).toSet();
    _readingDays = (_prefs.getStringList(_key('reading_days')) ?? []).toSet();
    _fontSize = _prefs.getDouble('reader_font_size') ?? 18;
    _unsent = (_prefs.getStringList(_key('unsent_stories')) ?? []).toSet();
    _unsentDeletes = (_prefs.getStringList(_key('unsent_deletes')) ?? []).toSet();
    _profileWorks = _prefs.getStringList(_key('profile_works')) ?? [];
    final photo = _prefs.getString(_key('user_photo'));
    _photo = photo == null ? null : base64Decode(photo);
    final stories = _prefs.getString(_key('user_stories'));
    _userStories = stories == null ? [] : _decodeStories(stories);
    _published = [];
    _following = [];
    _notices = [];
    _stats = {};
    _ratings.clear();
    final ratings = _prefs.getString(_key('story_ratings'));
    if (ratings != null) {
      _ratings.addAll((jsonDecode(ratings) as Map<String, dynamic>).cast<String, int>());
    }
    _comments.clear();
    final comments = cloud == null ? _prefs.getString('story_comments') : null;
    if (comments != null) {
      (jsonDecode(comments) as Map<String, dynamic>).forEach((id, list) {
        _comments[id] = [
          for (final json in list as List) StoryComment.fromJson(json as Map<String, dynamic>),
        ];
      });
    }
    _positions.clear();
    final positions = _prefs.getString(_key('reading_positions'));
    if (positions != null) {
      (jsonDecode(positions) as Map<String, dynamic>).forEach((id, value) {
        final v = value as List;
        _positions[id] = ReadingPosition(v[0] as int, (v[1] as num).toDouble(), v[2] as int);
      });
    }
  }

  static List<UserStory> _decodeStories(String json) => (jsonDecode(json) as List)
      .map((story) => UserStory.fromJson(story as Map<String, dynamic>))
      .toList();

  /// Нэвтэрсэн хэрэглэгчийн өгөгдлийг нээнэ.
  Future<void> openAccount(String uid) async {
    if (_uid == uid) return;
    _pushTimer?.cancel();
    _uid = uid;
    _refreshedAt = null;
    final claimed = await _claimDeviceData();
    _load();
    notifyListeners();
    await refresh();
    if (claimed && _uid == uid) await _sendClaimed();
  }

  void closeAccount() {
    _pushTimer?.cancel();
    _uid = null;
    _load();
    notifyListeners();
  }

  static const _deviceKeys = [
    'favorites',
    'bookmarks',
    'followed_authors',
    'saved_quotes',
    'reading_positions',
    'reading_days',
    'story_ratings',
    'profile_works',
  ];

  /// Бүртгэлтэй болохоос өмнө энэ төхөөрөмж дээр бичсэн зүйлсийг анх нэвтэрсэн хүнд шилжүүлнэ.
  /// Нийтэлсэн түүх ноорог болно: одоо нийтэлбэл бүх хүнд харагдах тул өөрөө шийднэ.
  Future<bool> _claimDeviceData() async {
    if (_prefs.getString('device_data_owner') != null) return false;
    try {
      final stories = _prefs.getString('user_stories');
      if (stories != null) {
        final drafts = [for (final story in _decodeStories(stories)) story.asDraft()];
        await _prefs.setString(_key('user_stories'), _encodeStories(drafts));
        await _prefs.setStringList(_key('unsent_stories'), [for (final s in drafts) s.id]);
      }
      for (final name in _deviceKeys) {
        final value = _prefs.get(name);
        if (value is String) await _prefs.setString(_key(name), value);
        if (value is List) await _prefs.setStringList(_key(name), value.cast<String>());
      }
      await _prefs.setString('device_data_owner', _uid!);
      return true;
    } catch (error) {
      // Санах ой хүрэлцээгүй бол хуучин өгөгдөл хэвээрээ, дараагийн удаа дахин оролдоно.
      debugPrint('Хуучин өгөгдөл шилжүүлж чадсангүй: $error');
      return false;
    }
  }

  /// Шилжүүлсэн like, үнэлгээ, профайлыг серверт нэмнэ. Болохгүй нь алгасагдана.
  Future<void> _sendClaimed() async {
    final uid = _uid!;
    Future<void> attempt(Future<void> Function() action) async {
      try {
        await action();
      } catch (error) {
        debugPrint('Хуучин өгөгдөл илгээж чадсангүй: $error');
      }
    }

    for (final id in _prefs.getStringList('favorites') ?? const <String>[]) {
      await attempt(() => cloud!.setLike(uid, id, true));
    }
    for (final id in (_prefs.getStringList('profile_works') ?? const <String>[]).reversed) {
      await attempt(() => cloud!.setWork(uid, id, true));
    }
    final ratings = _prefs.getString('story_ratings');
    if (ratings != null) {
      for (final MapEntry(:key, :value) in (jsonDecode(ratings) as Map).entries) {
        await attempt(() => cloud!.setRating(uid, key as String, value as int));
      }
    }
    final oldBio = _prefs.getString('user_bio') ?? '';
    final oldBook = _prefs.getString('user_favorite_book') ?? '';
    final oldPhoto = _prefs.getString('user_photo');
    if (bio.isEmpty && favoriteBook.isEmpty && _photo == null) {
      Future<void> send(String username) => saveProfile(
        name: userName,
        username: username,
        bio: oldBio,
        favoriteBook: oldBook,
        photo: oldPhoto == null ? null : base64Decode(oldPhoto),
      );
      await attempt(() async {
        try {
          await send(_prefs.getString('user_username') ?? '');
        } on UsernameTaken {
          await send('');
        }
      });
    }
    await refresh();
  }

  /// Серверээс шинэчилнэ. Алдаа гарвал энэ төхөөрөмж дээрх хуулбар хэвээр үлдэнэ.
  Future<void> refresh() async {
    final uid = _uid;
    final cloud = this.cloud;
    if (uid == null || cloud == null) return;
    _refreshedAt = DateTime.now();
    try {
      await _push();
      _touched
        ..clear()
        ..addAll(_unsent)
        ..addAll(_unsentDeletes);
      final data = await cloud.fetchAll(uid);
      if (_uid != uid) return;
      // Татаж байх хооронд зассан, эсвэл серверт очоогүй түүхийг хуучнаар дарж бичихгүй.
      _userStories = [
        ..._userStories.where((story) => _touched.contains(story.id)),
        ...data.ownStories.where((story) => !_touched.contains(story.id)),
      ];
      _published = data.published;
      _favorites = data.likes.toSet();
      _profileWorks = data.works;
      _ratings
        ..clear()
        ..addAll(data.ratings);
      _stats = data.stats;
      notifyListeners();
      await _cacheAll(data.profile);
      if (cloud.hasBooks) {
        final following = await cloud.fetchFollowing(uid);
        if (_uid != uid) return;
        _following = following;
        await loadNotices();
      }
    } catch (error) {
      debugPrint('Серверээс шинэчилж чадсангүй: $error');
      if (_uid == uid) _errors.add('sync_failed');
    }
  }

  /// Таб солих бүрд дуудагдана, гэхдээ минутад нэгээс олон татахгүй.
  void refreshIfOld() {
    final last = _refreshedAt;
    if (last == null || DateTime.now().difference(last) > const Duration(minutes: 1)) {
      unawaited(refresh());
    }
  }

  Future<void> _cacheAll(CloudProfile profile) async {
    final uid = _uid;
    await _cacheProfile(profile);
    final path = profile.photoPath;
    if (path == null) {
      _photo = null;
      await _prefs.remove(_key('user_photo'));
      await _prefs.remove(_key('photo_path'));
    } else if (path != _prefs.getString(_key('photo_path')) || _photo == null) {
      final bytes = await cloud!.downloadPhoto(path);
      if (_uid != uid) return;
      _photo = bytes;
      await _prefs.setString(_key('user_photo'), base64Encode(bytes));
      await _prefs.setString(_key('photo_path'), path);
    }
    notifyListeners();
    await _prefs.setStringList(_key('favorites'), _favorites.toList());
    await _prefs.setStringList(_key('profile_works'), _profileWorks);
    await _prefs.setString(_key('story_ratings'), jsonEncode(_ratings));
    await _saveStories();
  }

  Future<void> _cacheProfile(CloudProfile profile) async {
    await _prefs.setString(_key('user_name'), profile.nickname);
    await _prefs.setString(_key('user_username'), profile.username);
    await _prefs.setString(_key('user_bio'), profile.bio);
    await _prefs.setString(_key('user_favorite_book'), profile.favoriteBook);
    notifyListeners();
  }

  // --- Мэдэгдэл, дагах ------------------------------------------------------------

  /// Шинэ нь эхэндээ
  List<AppNotice> get notices => _notices;
  int get unreadNotices => _notices.where((notice) => notice.unread).length;

  Future<void> loadNotices() async {
    final uid = _uid;
    final cloud = this.cloud;
    if (cloud == null || uid == null || !cloud.hasBooks) return;
    final notices = await cloud.fetchNotices();
    if (_uid != uid) return;
    _notices = notices;
    notifyListeners();
  }

  /// Одоо жагсаалтад байгааг уншсан болгоно. Дэлгэцийн тоо шууд алга болно.
  Future<void> markNoticesRead() async {
    if (unreadNotices == 0) return;
    final until = _notices.first.at;
    await cloud!.markNoticesRead(until);
    await loadNotices();
  }

  List<Person> get following => _following;
  bool isFollowingUser(String id) => _following.any((person) => person.id == id);

  /// Амжилттай бол true
  Future<bool> toggleFollowUser(Person person) {
    final previous = _following;
    final on = !isFollowingUser(person.id);
    _following = on
        ? [person, ...previous]
        : previous.where((other) => other.id != person.id).toList();
    notifyListeners();
    return _send((cloud, uid) => cloud.setFollow(uid, person.id, on), () => _following = previous);
  }

  // --- Унших -------------------------------------------------------------------

  String get userName => _prefs.getString(_key('user_name')) ?? 'Reader';
  String get bio => _prefs.getString(_key('user_bio')) ?? '';
  String get username => _prefs.getString(_key('user_username')) ?? '';
  String get favoriteBook => _prefs.getString(_key('user_favorite_book')) ?? '';
  Uint8List? get photo => _photo;
  double get fontSize => _fontSize;
  int get followingCount =>
      DiscoverSampleData.popularAuthors.where((author) => isFollowing(author.id)).length +
      _following.length;
  int get finishedCount =>
      catalog.where((story) => (_positions[story.id]?.progress ?? 0) >= 0.99).length;

  bool isFavorite(String id) => _favorites.contains(id);
  bool isBookmarked(String id) => _bookmarks.contains(id);
  bool isFollowing(String id) => _followed.contains(id);
  bool isQuoteSaved(String id) => _savedQuotes.contains(id);

  /// Сүүлд хадгалсан нь эхэндээ
  List<QuoteItem> get savedQuotes {
    final byId = {for (final quote in dailyQuotes) quote.id: quote};
    return [for (final id in _savedQuotes.toList().reversed) ?byId[id]];
  }

  static String _dayKey(DateTime day) =>
      DateTime(day.year, day.month, day.day).toIso8601String().substring(0, 10);
  static DateTime _dayBefore(DateTime day) => DateTime(day.year, day.month, day.day - 1);

  bool readOn(DateTime day) => _readingDays.contains(_dayKey(day));

  int _streakEnding(DateTime day) {
    var count = 0;
    while (readOn(day)) {
      count++;
      day = _dayBefore(day);
    }
    return count;
  }

  /// Дараалан уншсан өдөр. Өнөөдөр хараахан уншаагүй бол өчигдрийг хүртэл тоолно.
  int get streak {
    final now = DateTime.now();
    return _streakEnding(readOn(now) ? now : _dayBefore(now));
  }

  int get bestStreak =>
      _readingDays.fold(0, (best, day) => math.max(best, _streakEnding(DateTime.parse(day))));

  bool isOnProfile(String id) => _profileWorks.contains(id);

  /// Түүх серверт хадгалагдсан уу. Сервергүй үед үргэлж true.
  bool isSent(String id) => cloud == null || !_unsent.contains(id);

  /// Хэрэглэгчийн өгсөн од: 1–5, үнэлээгүй бол 0
  int ratingOf(String id) => _ratings[id] ?? 0;

  /// Бүх уншигчийн like, үнэлгээ. Сервергүй үед null.
  StoryStats? statsOf(String id) => _stats[id];

  /// Шинэ нь эхэндээ
  List<StoryComment> commentsOf(String id) => _comments[id] ?? const [];
  ReadingPosition? positionOf(String id) => _positions[id];

  /// Сүүлд зассан нь эхэндээ
  List<UserStory> get userStories =>
      [..._userStories]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  String coverUrl(String? cover) =>
      cover == null || cover.startsWith('art:') ? cover ?? '' : cloud?.coverUrl(cover) ?? '';

  StoryItem itemOf(UserStory story) => StoryItem(
    id: story.id,
    title: story.title,
    description: story.body,
    coverImageUrl: coverUrl(story.cover),
    authorId: _uid,
    authorName: userName,
    authorAvatarUrl: '',
    genre: story.genre,
    rating: _stats[story.id]?.average ?? 0,
    readTimeMinutes: readingMinutes(story.words),
    bookId: story.bookId,
    part: story.part,
    chapter: story.chapter,
  );

  /// Хэрэглэгчдийн нийтэлсэн зохиол: өөрийнх, дараа нь бусдынх
  List<StoryItem> get _community => [
    for (final story in userStories)
      if (story.published) itemOf(story),
    for (final story in _published) story.copyWith(rating: _stats[story.id]?.average),
  ];

  /// Жагсаалтад нэг ном нэг л удаа гарна.
  List<StoryItem> get communityStories => groupBooks(_community);

  /// Хайлтад гарах зохиолууд
  List<StoryItem> get searchable => [...communityStories, ...DiscoverSampleData.allStories];

  /// Апп дахь бүх уншиж болох түүх, бүлэг бүр тусдаа
  List<StoryItem> get catalog => [..._community, ...DiscoverSampleData.allStories];

  StoryItem? catalogStory(String id) => catalog.where((story) => story.id == id).firstOrNull;

  /// Уншигчид харагдах бүлгүүд дарааллаараа. Ганц зохиол бол хоосон.
  Future<List<StoryItem>> bookParts(StoryItem story) async {
    final bookId = story.bookId;
    final authorId = story.authorId;
    if (bookId == null) return const [];
    if (authorId != _uid && cloud != null) return cloud!.bookParts(authorId!, bookId);
    return [
      for (final own in ownParts(bookId))
        if (own.published) itemOf(own),
    ];
  }

  /// Өөрийн номын бүх бүлэг, ноорогтойгоо
  List<UserStory> ownParts(String? bookId) => bookId == null
      ? const []
      : (_userStories.where((story) => story.bookId == bookId).toList()
          ..sort((a, b) => a.part.compareTo(b.part)));

  /// Нэгээс олон бүлэгтэй юу
  bool isBook(UserStory story) => ownParts(story.bookId).length > 1;

  /// [story]-ийн номд залгах шинэ, хоосон бүлэг. Ганц зохиол байсан бол 1-р бүлэг болно.
  Future<UserStory> newPart(UserStory story) async {
    var first = story;
    if (story.bookId == null) {
      first = story.inBook(story.id, 1);
      await saveStory(first);
    }
    return UserStory(
      id: newStoryId(),
      title: first.title,
      body: '',
      genre: first.genre,
      cover: first.cover,
      bookId: first.bookId,
      part: ownParts(first.bookId).last.part + 1,
      updatedAt: DateTime.now(),
    );
  }

  List<StoryItem> get favorites => catalog.where((story) => isFavorite(story.id)).toList();
  List<StoryItem> get bookmarks => catalog.where((story) => isBookmarked(story.id)).toList();

  /// Профайл дээр "Миний дуртай зохиол" гэж харуулах түүхүүд, шинээр нэмсэн нь эхэндээ
  List<StoryItem> get profileWorks {
    final byId = {for (final story in catalog) story.id: story};
    return [for (final id in _profileWorks) ?byId[id]];
  }

  /// Эхэлсэн түүхүүд, сүүлд уншсан нь эхэндээ
  List<StoryItem> get reading {
    final byId = {for (final story in catalog) story.id: story};
    return [for (final id in _positions.keys.toList().reversed) ?byId[id]];
  }

  UserStory? userStory(String id) => _userStories.where((story) => story.id == id).firstOrNull;

  // --- Like, үнэлгээ, сэтгэгдэл ----------------------------------------------------

  /// Дэлгэц дээр шууд өөрчлөөд серверт илгээнэ. Сервер хүлээж авахгүй бол буцаана.
  Future<bool> _send(
    Future<void> Function(Cloud cloud, String uid) action,
    VoidCallback undo,
  ) async {
    final uid = _uid;
    final cloud = this.cloud;
    if (cloud == null || uid == null) return true;
    try {
      await action(cloud, uid);
      return true;
    } catch (error) {
      debugPrint('Серверт илгээж чадсангүй: $error');
      if (_uid == uid) {
        undo();
        notifyListeners();
        _errors.add('send_failed');
      }
      return false;
    }
  }

  Future<void> _updateStats(String storyId) async {
    if (cloud == null) return;
    try {
      _stats = {..._stats, ...await cloud!.fetchStats(storyId)};
      notifyListeners();
    } catch (error) {
      debugPrint('Тоо шинэчилж чадсангүй: $error');
    }
  }

  static void _flip(Set<String> set, String id) {
    if (!set.remove(id)) set.add(id);
  }

  Future<void> _toggle(Set<String> set, String name, String id) async {
    _flip(set, id);
    notifyListeners();
    await _prefs.setStringList(_key(name), set.toList());
  }

  Future<void> toggleBookmark(String id) => _toggle(_bookmarks, 'bookmarks', id);
  Future<void> toggleFollow(String id) => _toggle(_followed, 'followed_authors', id);
  Future<void> toggleQuote(String id) => _toggle(_savedQuotes, 'saved_quotes', id);

  Future<void> toggleFavorite(String id) async {
    final on = !isFavorite(id);
    _flip(_favorites, id);
    notifyListeners();
    final sent = await _send(
      (cloud, uid) => cloud.setLike(uid, id, on),
      () => on ? _favorites.remove(id) : _favorites.add(id),
    );
    if (!sent) return;
    await _prefs.setStringList(_key('favorites'), _favorites.toList());
    await _updateStats(id);
  }

  /// Амжилттай бол true
  Future<bool> toggleProfileWork(String id) async {
    final previous = _profileWorks;
    final on = !isOnProfile(id);
    _profileWorks = on ? [id, ...previous] : previous.where((other) => other != id).toList();
    notifyListeners();
    final sent = await _send(
      (cloud, uid) => cloud.setWork(uid, id, on),
      () => _profileWorks = previous,
    );
    if (sent) await _prefs.setStringList(_key('profile_works'), _profileWorks);
    return sent;
  }

  /// [stars] 0 бол үнэлгээг арилгана.
  Future<void> setRating(String id, int stars) async {
    final previous = ratingOf(id);
    void apply(int value) => value == 0 ? _ratings.remove(id) : _ratings[id] = value;
    apply(stars);
    notifyListeners();
    final sent = await _send(
      (cloud, uid) => cloud.setRating(uid, id, stars),
      () => apply(previous),
    );
    if (!sent) return;
    await _prefs.setString(_key('story_ratings'), jsonEncode(_ratings));
    await _updateStats(id);
  }

  Future<void> loadComments(String storyId) async {
    if (cloud == null) return;
    _comments[storyId] = await cloud!.fetchComments(storyId);
    notifyListeners();
  }

  /// Хадгалж чадахгүй бол алдаа шиднэ: бичсэн текст талбартаа үлдэнэ.
  Future<void> addComment(String storyId, String text) async {
    if (cloud != null) {
      final comment = await cloud!.addComment(_uid!, storyId, text);
      _comments[storyId] = [comment, ...commentsOf(storyId)];
      notifyListeners();
      return;
    }
    final now = DateTime.now();
    final previous = commentsOf(storyId);
    _comments[storyId] = [
      StoryComment(id: 'c${now.microsecondsSinceEpoch}', text: text, createdAt: now),
      ...previous,
    ];
    try {
      await _saveComments();
    } catch (_) {
      _comments[storyId] = previous;
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  /// Өөрийн сэтгэгдэл, эсвэл өөрийн түүх дээрх сэтгэгдлийг устгаж болно.
  bool canDeleteComment(String storyId, StoryComment comment) =>
      comment.authorId == _uid || userStory(storyId) != null;

  Future<void> deleteComment(String storyId, String commentId) async {
    final previous = commentsOf(storyId);
    _comments[storyId] = previous.where((c) => c.id != commentId).toList();
    notifyListeners();
    if (cloud == null) return _saveComments();
    await _send((cloud, _) => cloud.deleteComment(commentId), () => _comments[storyId] = previous);
  }

  Future<void> _saveComments() => _prefs.setString(
    'story_comments',
    jsonEncode({
      for (final entry in _comments.entries)
        if (entry.value.isNotEmpty) entry.key: [for (final c in entry.value) c.toJson()],
    }),
  );

  // --- Профайл, тохиргоо ------------------------------------------------------------

  Future<void> setFontSize(double value) async {
    _fontSize = value;
    notifyListeners();
    await _prefs.setDouble('reader_font_size', value);
  }

  Future<void> setUserName(String name) async {
    await _prefs.setString(_key('user_name'), name);
    notifyListeners();
  }

  /// Хадгалж чадахгүй бол алдаа шиднэ ([UsernameTaken] байж болно).
  Future<void> saveProfile({
    required String name,
    required String username,
    required String bio,
    required String favoriteBook,
    required Uint8List? photo,
  }) async {
    final photoChanged = !identical(photo, _photo);
    final uid = _uid;
    final cloud = this.cloud;
    if (cloud != null && uid != null) {
      final oldPath = _prefs.getString(_key('photo_path'));
      final newPath = !photoChanged
          ? oldPath
          : photo == null
          ? null
          : await cloud.uploadPhoto(uid, photo);
      final profile = CloudProfile(
        id: uid,
        nickname: name,
        username: username,
        bio: bio,
        favoriteBook: favoriteBook,
        photoPath: newPath,
      );
      try {
        await cloud.saveProfile(profile);
      } catch (_) {
        if (photoChanged && newPath != null) cloud.deletePhoto(newPath).ignore();
        rethrow;
      }
      if (oldPath != null && oldPath != newPath) cloud.deletePhoto(oldPath).ignore();
      if (newPath == null) {
        await _prefs.remove(_key('photo_path'));
      } else {
        await _prefs.setString(_key('photo_path'), newPath);
      }
    }
    // Зургийг эхэлж хадгална: санах ой дүүрсэн бол бусад талбар өөрчлөгдөхгүй.
    if (photo == null) {
      await _prefs.remove(_key('user_photo'));
    } else if (photoChanged) {
      await _prefs.setString(_key('user_photo'), base64Encode(photo));
    }
    _photo = photo;
    await _prefs.setString(_key('user_name'), name);
    await _prefs.setString(_key('user_username'), username);
    await _prefs.setString(_key('user_bio'), bio);
    await _prefs.setString(_key('user_favorite_book'), favoriteBook);
    notifyListeners();
  }

  Future<void> savePosition(String id, ReadingPosition position) async {
    _positions.remove(id); // дахин нэмэхэд сүүлд уншсан болж эрэмбэлэгдэнэ
    _positions[id] = position;
    notifyListeners();
    await _savePositions();
  }

  /// Өнөөдрийг уншсан өдөр болгоно. Өнөөдөр анх удаа бол true.
  bool markReadToday() {
    if (!_readingDays.add(_dayKey(DateTime.now()))) return false;
    notifyListeners();
    unawaited(_prefs.setStringList(_key('reading_days'), _readingDays.toList()));
    return true;
  }

  Future<void> _savePositions() => _prefs.setString(
    _key('reading_positions'),
    jsonEncode({
      for (final entry in _positions.entries)
        entry.key: [entry.value.chapter, entry.value.offset, entry.value.chapterCount],
    }),
  );

  // --- Өөрийн түүх --------------------------------------------------------------

  void _markUnsent(String id) {
    if (cloud == null) return;
    _touched.add(id);
    _unsent.add(id);
    _schedulePush(const Duration(seconds: 2));
  }

  Future<void> saveStory(UserStory story) async {
    _userStories = [
      story,
      for (final other in _userStories)
        if (other.id != story.id) _sharingBook(other, story),
    ];
    _markUnsent(story.id);
    notifyListeners();
    await _saveUnsent();
    await _saveStories();
  }

  /// Номын нэр, төрөл, хавтсыг нэг бүлэгт солиход бусад бүлэгт нь ч солигдоно.
  UserStory _sharingBook(UserStory other, UserStory saved) {
    if (saved.bookId == null || other.bookId != saved.bookId) return other;
    if (other.title == saved.title && other.genre == saved.genre && other.cover == saved.cover) {
      return other;
    }
    _markUnsent(other.id);
    return other.matching(saved);
  }

  /// Хэрэггүй болсон зургийг серверээс арилгана. Болохгүй бол зүгээр үлдэнэ.
  Future<void> discardCover(String? cover) async {
    if (cloud == null || cover == null || cover.startsWith('art:')) return;
    // Өөр бүлэг ашигласаар байгаа, эсвэл сервер дээр хараахан солигдоогүй байж болно.
    if (_unsent.isNotEmpty || _userStories.any((story) => story.cover == cover)) return;
    try {
      await cloud!.deleteCover(cover);
    } catch (error) {
      debugPrint('Хуучин хавтас устгаж чадсангүй: $error');
    }
  }

  Future<void> deleteStory(String id) async {
    final deleted = userStory(id);
    _userStories = _userStories.where((story) => story.id != id).toList();
    // Дундаас нь бүлэг устгавал дараагийнх нь дугаар урагшилна.
    if (deleted?.bookId case final bookId?) {
      _userStories = [
        for (final story in _userStories)
          if (story.bookId == bookId && story.part > deleted!.part)
            story.inBook(bookId, story.part - 1)
          else
            story,
      ];
      for (final story in ownParts(bookId)) {
        if (story.part >= deleted!.part) _markUnsent(story.id);
      }
    }
    unawaited(discardCover(deleted?.cover));
    if (cloud != null) {
      _touched.add(id);
      _unsent.remove(id);
      _unsentDeletes.add(id);
      _schedulePush(Duration.zero);
    }
    _positions.remove(id);
    _ratings.remove(id);
    _comments.remove(id);
    _favorites.remove(id);
    _bookmarks.remove(id);
    _profileWorks = _profileWorks.where((other) => other != id).toList();
    notifyListeners();
    await _saveStories();
    await _saveUnsent();
    await _savePositions();
    await _prefs.setString(_key('story_ratings'), jsonEncode(_ratings));
    await _prefs.setStringList(_key('favorites'), _favorites.toList());
    await _prefs.setStringList(_key('bookmarks'), _bookmarks.toList());
    await _prefs.setStringList(_key('profile_works'), _profileWorks);
    if (cloud == null) await _saveComments();
  }

  static String _encodeStories(List<UserStory> stories) =>
      jsonEncode([for (final story in stories) story.toJson()]);

  Future<void> _saveStories() =>
      _prefs.setString(_key('user_stories'), _encodeStories(_userStories));

  Future<void> _saveUnsent() async {
    if (cloud == null) return;
    await _prefs.setStringList(_key('unsent_stories'), _unsent.toList());
    await _prefs.setStringList(_key('unsent_deletes'), _unsentDeletes.toList());
  }

  void _schedulePush(Duration delay) {
    _pushTimer?.cancel();
    _pushTimer = Timer(delay, () => unawaited(_push()));
  }

  /// Хүлээгдэж буй түүхүүдийг одоо илгээнэ. Амжилттай эсэхийг [isSent]-ээр шалгана.
  Future<void> sendNow() async {
    _pushTimer?.cancel();
    // Явж байгаа илгээлт хуучин хувилбартай байж болох тул дуусмагц дахин илгээнэ.
    await _pushing;
    await _push();
  }

  Future<void> _push() => _pushing ??= _pushAll().whenComplete(() => _pushing = null);

  Future<void> _pushAll() async {
    final uid = _uid;
    final cloud = this.cloud;
    if (uid == null || cloud == null || (_unsent.isEmpty && _unsentDeletes.isEmpty)) return;
    var failed = false;
    Future<void> attempt(Future<void> Function() action) async {
      if (_uid != uid) return;
      try {
        await action();
      } catch (error) {
        debugPrint('Түүх илгээж чадсангүй: $error');
        failed = true;
      }
    }

    for (final id in [..._unsentDeletes]) {
      await attempt(() async {
        await cloud.deleteStory(id);
        if (_uid == uid) _unsentDeletes.remove(id);
      });
    }
    for (final id in [..._unsent]) {
      await attempt(() async {
        final story = userStory(id);
        if (story != null) await cloud.saveStory(uid, story);
        // Илгээж байх хооронд дахин зассан бол хүлээгдсэн хэвээр үлдэнэ.
        if (_uid == uid && identical(story, userStory(id))) _unsent.remove(id);
      });
    }
    if (_uid != uid) return;
    notifyListeners();
    try {
      await _saveUnsent();
    } catch (error) {
      debugPrint('Санах ой дүүрсэн: $error');
    }
    // Сүлжээгүй үед нэг л удаа мэдэгдээд чимээгүй дахин оролдоно.
    if (failed && !_pushFailed) _errors.add('push_failed');
    _pushFailed = failed;
    if (_unsent.isNotEmpty || _unsentDeletes.isNotEmpty) {
      _schedulePush(failed ? const Duration(seconds: 30) : const Duration(seconds: 2));
    }
  }

  @override
  void dispose() {
    _pushTimer?.cancel();
    _errors.close();
    super.dispose();
  }
}
