import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'classic_stories.dart';

/// Data models for Discover screen

/// Story model for featured and trending stories
class StoryItem {
  const StoryItem({
    required this.id,
    required this.title,
    required this.description,
    required this.coverImageUrl,
    required this.authorName,
    required this.authorAvatarUrl,
    this.authorId,
    required this.genre,
    required this.rating,
    required this.readTimeMinutes,
  });

  final String id;
  final String title;
  final String description;
  final String coverImageUrl;
  final String authorName;
  final String authorAvatarUrl;

  /// Бүртгэлтэй хэрэглэгчийн зохиол бол түүний дугаар
  final String? authorId;
  final String genre;
  final double rating;
  final int readTimeMinutes;

  StoryItem copyWith({
    double? rating,
  }) {
    return StoryItem(
      id: id,
      title: title,
      description: description,
      coverImageUrl: coverImageUrl,
      authorName: authorName,
      authorAvatarUrl: authorAvatarUrl,
      authorId: authorId,
      genre: genre,
      rating: rating ?? this.rating,
      readTimeMinutes: readTimeMinutes,
    );
  }
}

/// Author model for popular authors section
class AuthorItem {
  const AuthorItem({
    required this.id,
    required this.name,
    required this.bio,
    required this.avatarUrl,
    required this.followersCount,
    required this.storiesCount,
    this.isFollowing = false,
  });

  final String id;
  final String name;
  final String bio;
  final String avatarUrl;
  final int followersCount;
  final int storiesCount;
  final bool isFollowing;

  AuthorItem copyWith({
    bool? isFollowing,
  }) {
    return AuthorItem(
      id: id,
      name: name,
      bio: bio,
      avatarUrl: avatarUrl,
      followersCount: followersCount,
      storiesCount: storiesCount,
      isFollowing: isFollowing ?? this.isFollowing,
    );
  }
}

/// Quote model for Quote of the Day
class QuoteItem {
  const QuoteItem({
    required this.id,
    required this.text,
    required this.author,
    required this.authorAvatarUrl,
    this.isSaved = false,
  });

  final String id;
  final String text;
  final String author;
  final String authorAvatarUrl;
  final bool isSaved;

  QuoteItem copyWith({
    bool? isSaved,
  }) {
    return QuoteItem(
      id: id,
      text: text,
      author: author,
      authorAvatarUrl: authorAvatarUrl,
      isSaved: isSaved ?? this.isSaved,
    );
  }
}

/// AI Tool model for AI Tools Preview
class AIToolItem {
  const AIToolItem({
    required this.id,
    required this.title,
    required this.description,
    required this.iconName,
    required this.color,
    this.isNew = false,
  });

  final String id;
  final String title;
  final String description;
  final String iconName; // Maps to IconData
  final Color color;
  final bool isNew;
}

/// Filter options for search
class SearchFilter {
  const SearchFilter({
    this.genres = const [],
    this.authors = const [],
    this.minRating = 0.0,
    this.sortBy = SortBy.relevance,
  });

  final List<String> genres;
  final List<String> authors;
  final double minRating;
  final SortBy sortBy;

  SearchFilter copyWith({
    List<String>? genres,
    List<String>? authors,
    double? minRating,
    SortBy? sortBy,
  }) {
    return SearchFilter(
      genres: genres ?? this.genres,
      authors: authors ?? this.authors,
      minRating: minRating ?? this.minRating,
      sortBy: sortBy ?? this.sortBy,
    );
  }
}

enum SortBy {
  relevance,
  newest,
  popular,
  rating,
}

/// Түүхийн төрлүүд
const storyGenres = [
  'Fantasy',
  'Romance',
  'Sci-Fi',
  'Mystery',
  'Thriller',
  'Historical Fiction',
  'Literary Fiction',
  'Self-Help',
  'Horror',
  'Young Adult',
  'Non-Fiction',
  'Poetry',
  'Folk Tale',
];

/// Sample data for Discover screen
class DiscoverSampleData {
  /// Апп дотор бэлэн байгаа бүх зохиол
  static final List<StoryItem> allStories = [for (final story in classicStories) story.item];

  /// Нүүр хуудсанд санал болгох, төрөл бүрээс сонгосон зохиолууд
  static final List<StoryItem> recommendedStories = [
    for (final id in const [
      'mn-shuvuun-saaral',
      'mn-erkhii-mergen',
      'mn-minii-nutag',
      'w-match-girl',
      'mn-khudoo-tal',
      'mn-khukhuu-namjil',
      'mn-ulemjiin-chanar',
      'mn-khuuchin-khuu',
    ])
      ?classicStory(id)?.item,
  ];

  static List<AuthorItem> get popularAuthors => [
        AuthorItem(
          id: 'a1',
          name: 'Нийл Гэйман',
          bio: 'Орчин үеийн домог, уран зөгнөлт түүхийн мастэр зохиолч',
          avatarUrl: 'https://picsum.photos/seed/gaiman/100/100',
          followersCount: 2400000,
          storiesCount: 47,
        ),
        AuthorItem(
          id: 'a2',
          name: 'Маргарет Этвуд',
          bio: 'Уран зөгнөл, яруу найргийн шагналт зохиолч',
          avatarUrl: 'https://picsum.photos/seed/atwood/100/100',
          followersCount: 1800000,
          storiesCount: 38,
        ),
        AuthorItem(
          id: 'a3',
          name: 'Харуки Мураками',
          bio: 'Бодит ба зүүдний ертөнцийг хослуулсан сурреалист зохиолч',
          avatarUrl: 'https://picsum.photos/seed/murakami/100/100',
          followersCount: 2100000,
          storiesCount: 32,
        ),
        AuthorItem(
          id: 'a4',
          name: 'Чимаманда Нгози Адичи',
          bio: 'Таних ой, феминизм, соёлын сэдвийг судалдаг Нигерийн зохиолч',
          avatarUrl: 'https://picsum.photos/seed/adichie/100/100',
          followersCount: 1500000,
          storiesCount: 24,
        ),
        AuthorItem(
          id: 'a5',
          name: 'Брэндон Сандерсон',
          bio: 'Нарийн бүтэцтэй шидийн ертөнцөөрөө алдартай эпик фэнтези зохиолч',
          avatarUrl: 'https://picsum.photos/seed/sanderson/100/100',
          followersCount: 1900000,
          storiesCount: 56,
        ),
      ];

  static QuoteItem get quoteOfTheDay => const QuoteItem(
        id: 'q1',
        text:
            'Түүх бол хүн төрөлхтний нийтлэг хэл. Энэ нь биднийг цаг хугацаа, зай, ялгааг үл харгалзан холбодог.',
        author: 'Тахир Шах',
        authorAvatarUrl: 'https://picsum.photos/seed/shah/100/100',
      );

  static List<AIToolItem> get aiTools => [
        AIToolItem(
          id: 'ai1',
          title: 'Санаа үүсгэгч',
          description: 'Өвөрмөц түүхийн санаагаар бүтээлч сэтгэлгээгээ асаа',
          iconName: 'lightbulb',
          color: AppTheme.accentGold,
          isNew: true,
        ),
        AIToolItem(
          id: 'ai2',
          title: 'AI бичих туслах',
          description: 'Ухаалаг зөвлөмжөөр бичвэрээ сайжруул',
          iconName: 'auto_fix_high',
          color: AppTheme.accentCoral,
        ),
        AIToolItem(
          id: 'ai3',
          title: 'Өгүүлэмж зохиогч',
          description: 'Бүтэцтэй заавраар сонирхолтой өрнөл бүтээ',
          iconName: 'timeline',
          color: AppTheme.accentSage,
        ),
        AIToolItem(
          id: 'ai4',
          title: 'Түүхээ үргэлжлүүл',
          description: 'Гацах хэрэггүй — дараагийн үйл явдлыг AI санал болгоё',
          iconName: 'arrow_forward',
          color: AppTheme.accentLavender,
          isNew: true,
        ),
      ];
}