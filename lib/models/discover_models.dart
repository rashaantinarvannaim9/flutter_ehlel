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
    this.bookId,
    this.part = 1,
    this.chapter = '',
    this.parts = 1,
  });

  final String id;
  final String title;
  final String description;

  /// Зохиолч сонгосон хавтас (BookCover.cover). Хоосон бол өөрийн эсвэл төрлийн зураг.
  final String coverImageUrl;
  final String authorName;
  final String authorAvatarUrl;

  /// Бүртгэлтэй хэрэглэгчийн зохиол бол түүний дугаар
  final String? authorId;
  final String genre;
  final double rating;
  final int readTimeMinutes;

  /// Бүлэгтэй ном бол бүх бүлэгт нь ижил дугаар
  final String? bookId;
  final int part;
  final String chapter;

  /// Жагсаалтад нэг ном болж нийлсэн бүлгийн тоо ([groupBooks])
  final int parts;

  StoryItem copyWith({double? rating, int? parts}) {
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
      bookId: bookId,
      part: part,
      chapter: chapter,
      parts: parts ?? this.parts,
    );
  }
}

/// Нэг номын бүлгүүдийг эхний бүлгээр нь төлөөлүүлж нэг мөр болгоно.
List<StoryItem> groupBooks(Iterable<StoryItem> stories) {
  final books = <Object, StoryItem>{};
  for (final story in stories) {
    final key = story.bookId == null ? story.id : (story.authorId, story.bookId);
    final known = books[key];
    final first = known == null || story.part < known.part ? story : known;
    books[key] = first.copyWith(parts: (known?.parts ?? 0) + 1);
  }
  return books.values.toList();
}

/// Апп дахь зохиолуудын зохиолч
class AuthorItem {
  const AuthorItem({
    required this.id,
    required this.name,
    required this.fullName,
    required this.years,
    required this.bio,
  });

  final String id;

  /// [StoryItem.authorName]-тэй таарах богино нэр
  final String name;
  final String fullName;
  final String years;
  final String bio;

  List<StoryItem> get stories => [
    for (final story in DiscoverSampleData.allStories)
      if (story.authorName == name) story,
  ];
}

/// AI хэрэгслүүдийг харуулах уу. Асаахын өмнө supabase/functions/ai-г Supabase дээр тавина.
const aiEnabled = false;

/// AI хэрэгсэл. [id] нь supabase/functions/ai доторх нэртэй ижил.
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

enum SortBy { relevance, newest, popular, rating }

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

  static const popularAuthors = <AuthorItem>[
    AuthorItem(
      id: 'natsagdorj',
      name: 'Д. Нацагдорж',
      fullName: 'Дашдоржийн Нацагдорж',
      years: '1906–1937',
      bio: 'Монголын орчин үеийн уран зохиолыг үндэслэгчдийн нэг, зохиолч, яруу найрагч. “Миний нутаг” шүлгээрээ алдартай.',
    ),
    AuthorItem(
      id: 'injannash',
      name: 'В. Инжаннаш',
      fullName: 'Ванчинбалын Инжаннаш',
      years: '1837–1892',
      bio: 'XIX зууны монгол уран зохиолын нэрт төлөөлөгч. “Хөх судар” түүхэн романыг бичсэн.',
    ),
    AuthorItem(
      id: 'danzanravjaa',
      name: 'Д. Данзанравжаа',
      fullName: 'Дулдуйтын Данзанравжаа',
      years: '1803–1856',
      bio: 'Говийн догшин ноён хутагт. Яруу найрагч, соён гэгээрүүлэгч, жүжгийн болон хөгжмийн зохиолч.',
    ),
    AuthorItem(
      id: 'tolstoi',
      name: 'Л. Н. Толстой',
      fullName: 'Лев Николаевич Толстой',
      years: '1828–1910',
      bio: 'Оросын их зохиолч. “Дайн ба энх”, “Анна Каренина” романуудын зохиогч.',
    ),
    AuthorItem(
      id: 'chekhov',
      name: 'А. П. Чехов',
      fullName: 'Антон Павлович Чехов',
      years: '1860–1904',
      bio: 'Оросын зохиолч, жүжгийн зохиолч, эмч. Богино өгүүллэгийн мастер.',
    ),
    AuthorItem(
      id: 'wilde',
      name: 'Оскар Уайльд',
      fullName: 'Оскар Уайльд',
      years: '1854–1900',
      bio: 'Ирландын зохиолч, яруу найрагч. “Дориан Грейн хөрөг” романы зохиогч.',
    ),
    AuthorItem(
      id: 'ohenry',
      name: 'О. Хенри',
      fullName: 'О. Хенри (Уильям Сидни Портер)',
      years: '1862–1910',
      bio: 'Санаанд оромгүй төгсгөлтэй богино өгүүллэгээрээ алдартай Америкийн зохиолч.',
    ),
    AuthorItem(
      id: 'gibran',
      name: 'Халил Жибран',
      fullName: 'Халил Жибран',
      years: '1883–1931',
      bio: 'Ливан гаралтай Америкийн зохиолч, яруу найрагч, зураач. “Зөнч” номын зохиогч.',
    ),
    AuthorItem(
      id: 'andersen',
      name: 'Х. К. Андерсен',
      fullName: 'Ханс Кристиан Андерсен',
      years: '1805–1875',
      bio: 'Данийн зохиолч, үлгэрч. “Муухай дэгдээхэй”, “Цасан хатан” үлгэрүүдийн зохиогч.',
    ),
    AuthorItem(
      id: 'grimm',
      name: 'Ах дүү Гримм',
      fullName: 'Якоб ба Вильгельм Гримм',
      years: '1785–1863',
      bio: 'Герман ардын үлгэрийг цуглуулж хэвлүүлсэн ах дүү эрдэмтэд.',
    ),
    AuthorItem(
      id: 'aesop',
      name: 'Эзоп',
      fullName: 'Эзоп',
      years: 'МЭӨ VI зуун',
      bio: 'Эртний Грекийн домогт үлгэрч. Амьтдын тухай ёгт үлгэрүүд нь түүний нэртэй холбоотой.',
    ),
  ];

  static AuthorItem? authorNamed(String name) =>
      popularAuthors.where((author) => author.name == name).firstOrNull;

  static List<AIToolItem> get aiTools => [
    AIToolItem(
      id: 'ideas',
      title: 'Санаа үүсгэгч',
      description: 'Өвөрмөц түүхийн санаагаар бүтээлч сэтгэлгээгээ асаа',
      iconName: 'lightbulb',
      color: AppTheme.accentGold,
      isNew: true,
    ),
    AIToolItem(
      id: 'improve',
      title: 'AI бичих туслах',
      description: 'Ухаалаг зөвлөмжөөр бичвэрээ сайжруул',
      iconName: 'auto_fix_high',
      color: AppTheme.accentCoral,
    ),
    AIToolItem(
      id: 'outline',
      title: 'Өгүүлэмж зохиогч',
      description: 'Бүтэцтэй заавраар сонирхолтой өрнөл бүтээ',
      iconName: 'timeline',
      color: AppTheme.accentSage,
    ),
    AIToolItem(
      id: 'continue',
      title: 'Түүхээ үргэлжлүүл',
      description: 'Гацах хэрэггүй — дараагийн үйл явдлыг AI санал болгоё',
      iconName: 'arrow_forward',
      color: AppTheme.accentLavender,
      isNew: true,
    ),
  ];
}
