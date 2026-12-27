import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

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
    this.isFeatured = false,
    this.isFavorite = false,
    this.isBookmarked = false,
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
  final bool isFeatured;
  final bool isFavorite;
  final bool isBookmarked;

  StoryItem copyWith({
    bool? isFavorite,
    bool? isBookmarked,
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
      isFeatured: isFeatured,
      isFavorite: isFavorite ?? this.isFavorite,
      isBookmarked: isBookmarked ?? this.isBookmarked,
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
];

/// Sample data for Discover screen
class DiscoverSampleData {
  static List<StoryItem> get allStories =>
      [...featuredStories, ...trendingStories, ...recommendedStories];

  static List<StoryItem> get featuredStories => [
        StoryItem(
          id: '1',
          title: 'Шөнө дундын номын сан',
          description:
              'Амь ба үхлийн зааг дээр нэгэн номын сан бий. Нора Сийд Шөнө дундын номын санд очиж, амьдралаа дахин зөв болгох боломж олно.',
          coverImageUrl: 'https://picsum.photos/seed/midnight/400/600',
          authorName: 'Мэтт Хэйг',
          authorAvatarUrl: 'https://picsum.photos/seed/author1/100/100',
          genre: 'Fantasy',
          rating: 4.8,
          readTimeMinutes: 12,
          isFeatured: true,
        ),
        StoryItem(
          id: '2',
          title: 'Төслийн “Хэйл Мэри”',
          description:
              'Райланд Грэйс хүн төрөлхтөн болон дэлхийг аврах сүүлийн боломжийн аянд ганцаараа үлдсэн амьд хүн юм.',
          coverImageUrl: 'https://picsum.photos/seed/hailmary/400/600',
          authorName: 'Энди Вейр',
          authorAvatarUrl: 'https://picsum.photos/seed/author2/100/100',
          genre: 'Sci-Fi',
          rating: 4.9,
          readTimeMinutes: 15,
          isFeatured: true,
        ),
        StoryItem(
          id: '3',
          title: 'Клара ба Нар',
          description:
              'Дэлгүүрийн буланд зогсож буй хиймэл найз Клара хүмүүсийн зан төлөвийг анхааралтай ажиглаж, ертөнцийг өөрийнхөөрөө ойлгож эхэлнэ.',
          coverImageUrl: 'https://picsum.photos/seed/klara/400/600',
          authorName: 'Казуо Ишигуро',
          authorAvatarUrl: 'https://picsum.photos/seed/author3/100/100',
          genre: 'Literary Fiction',
          rating: 4.5,
          readTimeMinutes: 10,
          isFeatured: true,
        ),
      ];

  static List<StoryItem> get trendingStories => [
        StoryItem(
          id: '4',
          title: 'Маргааш, маргааш, маргааш',
          description:
              'Хувь хүн, бүтээлч байдал, хүний харилцааны хэрэгцээний тухай сэтгэл хөдөлгөм түүх.',
          coverImageUrl: 'https://picsum.photos/seed/tomorrow/300/450',
          authorName: 'Габриэль Зевин',
          authorAvatarUrl: 'https://picsum.photos/seed/author4/100/100',
          genre: 'Romance',
          rating: 4.7,
          readTimeMinutes: 14,
        ),
        StoryItem(
          id: '5',
          title: 'Эвелин Хюгогийн долоон нөхөр',
          description:
              'Холливудын домогт од Эвелин Хюго өөрийн гялалзсан, шуугиант амьдралын үнэнийг эцэст нь хэлэхээр шийднэ.',
          coverImageUrl: 'https://picsum.photos/seed/evelyn/300/450',
          authorName: 'Тэйлор Женкинс Рийд',
          authorAvatarUrl: 'https://picsum.photos/seed/author5/100/100',
          genre: 'Historical Fiction',
          rating: 4.8,
          readTimeMinutes: 11,
        ),
        StoryItem(
          id: '6',
          title: 'Атом зуршил',
          description:
              'Сайн зуршил төлөвшүүлж, муу зуршлаасаа салахад туслах энгийн бөгөөд үр дүнтэй арга.',
          coverImageUrl: 'https://picsum.photos/seed/atomic/300/450',
          authorName: 'Жеймс Клир',
          authorAvatarUrl: 'https://picsum.photos/seed/author6/100/100',
          genre: 'Self-Help',
          rating: 4.9,
          readTimeMinutes: 8,
        ),
        StoryItem(
          id: '7',
          title: 'Чимээгүй өвчтөн',
          description:
              'Алисия Беренсоны амьдрал төгс мэт санагдах байсан ч нөхрөө буудсны дараа тэр үг дуугүй болно.',
          coverImageUrl: 'https://picsum.photos/seed/silent/300/450',
          authorName: 'Алекс Михаэлидэс',
          authorAvatarUrl: 'https://picsum.photos/seed/author7/100/100',
          genre: 'Thriller',
          rating: 4.6,
          readTimeMinutes: 9,
        ),
        StoryItem(
          id: '8',
          title: 'Хавчнууд дуулдаг газар',
          description:
              'Нууцлаг мөрдөн байцаалт, өсөж төлөвших түүх, байгалийн гоо үзэсгэлийг шингээсэн бүтээл.',
          coverImageUrl: 'https://picsum.photos/seed/crawdads/300/450',
          authorName: 'Делиа Оуэнс',
          authorAvatarUrl: 'https://picsum.photos/seed/author8/100/100',
          genre: 'Mystery',
          rating: 4.7,
          readTimeMinutes: 13,
        ),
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

  static List<StoryItem> get recommendedStories => [
        StoryItem(
          id: 'r1',
          title: 'Адди Ларюгийн үл үзэгдэх амьдрал',
          description: '18-р зууны Францад хийгдсэн хувь заяаны хэлцэл.',
          coverImageUrl: 'https://picsum.photos/seed/addie/250/350',
          authorName: 'В.Е. Шваб',
          authorAvatarUrl: 'https://picsum.photos/seed/schwab/100/100',
          genre: 'Fantasy',
          rating: 4.6,
          readTimeMinutes: 12,
          isFavorite: false,
          isBookmarked: false,
        ),
        StoryItem(
          id: 'r2',
          title: 'Мексикийн готик',
          description: '1950-иад оны Мексикийн нэгэн нууцлаг байшин.',
          coverImageUrl: 'https://picsum.photos/seed/gothic/250/350',
          authorName: 'Сильвиа Морено-Гарсиа',
          authorAvatarUrl: 'https://picsum.photos/seed/moreno/100/100',
          genre: 'Horror',
          rating: 4.4,
          readTimeMinutes: 10,
          isFavorite: false,
          isBookmarked: true,
        ),
        StoryItem(
          id: 'r3',
          title: 'Хөх тэнгисийн эргийн байшин',
          description: 'Ид шидийн арал, нууцлаг асрамжийн газар.',
          coverImageUrl: 'https://picsum.photos/seed/cerulean/250/350',
          authorName: 'Ти Жэй Клун',
          authorAvatarUrl: 'https://picsum.photos/seed/klune/100/100',
          genre: 'Fantasy',
          rating: 4.8,
          readTimeMinutes: 11,
          isFavorite: true,
          isBookmarked: false,
        ),
        StoryItem(
          id: 'r4',
          title: 'Дөрөв дэх жигүүр',
          description: 'Луу, дайны коллеж, амь насаараа өрсөлдөх сорилтууд.',
          coverImageUrl: 'https://picsum.photos/seed/fourth/250/350',
          authorName: 'Ребекка Яррос',
          authorAvatarUrl: 'https://picsum.photos/seed/yarros/100/100',
          genre: 'Fantasy',
          rating: 4.7,
          readTimeMinutes: 15,
          isFavorite: false,
          isBookmarked: false,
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