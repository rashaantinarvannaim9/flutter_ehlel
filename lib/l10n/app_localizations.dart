import 'package:flutter/material.dart';

class L10n {
  final Locale locale;
  const L10n(this.locale);

  static const supportedLocales = [Locale('en'), Locale('mn')];
  static const delegate = _L10nDelegate();

  static L10n of(BuildContext context) {
    return Localizations.of<L10n>(context, L10n) ?? const L10n(Locale('mn'));
  }

  String get languageCode => locale.languageCode;
  bool get isMn => languageCode == 'mn';

  static const Map<String, Map<String, String>> _t = {
    'welcome_title': {'en': 'Welcome to DREAMINK', 'mn': 'DREAMINK-д тавтай морил'},
    'welcome_subtitle': {'en': 'Your story begins here.', 'mn': 'Таны түүх эндээс эхэлнэ.'},
    'sign_up': {'en': 'Sign Up', 'mn': 'Бүртгүүлэх'},
    'sign_in': {'en': 'Sign In', 'mn': 'Нэвтрэх'},
    'name': {'en': 'Name', 'mn': 'Нэр'},
    'your_name': {'en': 'Your name', 'mn': 'Таны нэр'},
    'email': {'en': 'Email', 'mn': 'Имэйл'},
    'password': {'en': 'Password', 'mn': 'Нууц үг'},
    'enter_password': {'en': 'Enter your password', 'mn': 'Нууц үгээ оруулна уу'},
    'name_required': {'en': 'Please enter your name', 'mn': 'Нэрээ оруулна уу'},
    'email_invalid': {'en': 'Please enter a valid email', 'mn': 'Зөв имэйл оруулна уу'},
    'password_short': {'en': 'Password must be at least 6 characters', 'mn': 'Нууц үг хамгийн багадаа 6 тэмдэгт байна'},
    'please_wait': {'en': 'Please wait...', 'mn': 'Түр хүлээнэ үү...'},

    'home': {'en': 'Home', 'mn': 'Нүүр'},
    'discover': {'en': 'Discover', 'mn': 'Судлах'},
    'write': {'en': 'Write', 'mn': 'Бичих'},
    'library': {'en': 'Library', 'mn': 'Номын сан'},
    'profile': {'en': 'Profile', 'mn': 'Профайл'},
    'see_all': {'en': 'See All', 'mn': 'Бүгдийг харах'},
    'manage': {'en': 'Manage', 'mn': 'Удирдах'},

    'good_morning': {'en': 'Good morning, writer.', 'mn': 'Өглөөний мэнд, зохиолч минь.'},
    'good_afternoon': {'en': 'Good afternoon, writer.', 'mn': 'Өдрийн мэнд, зохиолч минь.'},
    'good_evening': {'en': 'Good evening, writer.', 'mn': 'Оройн мэнд, зохиолч минь.'},
    'your_library_awaits': {'en': 'Your library\nawaits.', 'mn': 'Таны номын сан\nхүлээж байна.'},
    'continue_reading': {'en': 'Continue Reading', 'mn': 'Үргэлжлүүлэн унших'},
    'your_stories': {'en': 'Your Stories', 'mn': 'Таны түүхүүд'},
    'quick_actions': {'en': 'Quick Actions', 'mn': 'Түргэн үйлдлүүд'},
    'new_story': {'en': 'New Story', 'mn': 'Шинэ түүх'},
    'start_writing': {'en': 'Start writing', 'mn': 'Бичиж эхлэх'},
    'ai_assist': {'en': 'AI Assist', 'mn': 'AI туслах'},
    'get_help_writing': {'en': 'Get help writing', 'mn': 'Бичихэд тусламж авах'},
    'import': {'en': 'Import', 'mn': 'Импорт'},
    'add_existing_work': {'en': 'Add existing work', 'mn': 'Бичсэн зүйлээ нэмэх'},
    'story_title': {'en': 'Story Title', 'mn': 'Түүхийн гарчиг'},
    'author_name': {'en': 'Author Name', 'mn': 'Зохиогчийн нэр'},
    'read_percent': {'en': '% read', 'mn': '% уншсан'},

    'start_a_new_story': {'en': 'Start a new story', 'mn': 'Шинэ түүх эхлүүлэх'},
    'let_imagination_flow': {'en': 'Let your\nimagination flow.', 'mn': 'Төсөөллөө\nчөлөөтэй урсга.'},
    'start_new_story': {'en': 'Start New Story', 'mn': 'Шинэ түүх эхлүүлэх'},
    'blank_canvas': {'en': 'Blank canvas for your imagination', 'mn': 'Таны төсөөлөлд зориулсан цэвэр цаас'},
    'ai_writing_tools': {'en': 'AI Writing Tools', 'mn': 'AI бичих хэрэгслүүд'},
    'your_drafts': {'en': 'Your Drafts', 'mn': 'Таны нооргууд'},

    'your_collection': {'en': 'Your collection', 'mn': 'Таны цуглуулга'},
    'all_stories_one_place': {'en': 'All your stories\nin one place.', 'mn': 'Таны бүх түүх\nнэг дор.'},
    'stories': {'en': 'Stories', 'mn': 'Түүхүүд'},
    'words': {'en': 'Words', 'mn': 'Үгс'},
    'reading_time': {'en': 'Reading Time', 'mn': 'Унших хугацаа'},

    'discover_stories': {'en': 'Discover stories', 'mn': 'Түүхүүдийг судлах'},
    'find_next_favorite': {'en': 'Find your next\nfavorite read.', 'mn': 'Дараагийн дуртай\nномоо ол.'},
    'search_hint': {'en': 'Search stories, authors, genres, quotes...', 'mn': 'Түүх, зохиогч, төрөл, ишлэл хайх...'},
    'featured_stories': {'en': 'Featured Stories', 'mn': 'Онцлох түүхүүд'},
    'trending_now': {'en': 'Trending Now', 'mn': 'Тренд болж буй'},
    'browse_by_genre': {'en': 'Browse by Genre', 'mn': 'Төрлөөр үзэх'},
    'popular_authors': {'en': 'Popular Authors', 'mn': 'Алдартай зохиогчид'},
    'top_rated': {'en': 'Top Rated', 'mn': 'Өндөр үнэлгээтэй'},
    'editors_picks': {'en': "Editor's Picks", 'mn': 'Редакторын сонголт'},
    'new_releases': {'en': 'New Releases', 'mn': 'Шинэ нийтлэлүүд'},
    'popular_quotes': {'en': 'Popular Quotes', 'mn': 'Алдартай ишлэлүүд'},
    'recommended_for_you': {'en': 'Recommended for You', 'mn': 'Танд санал болгох'},

    'edit_profile': {'en': 'Edit Profile', 'mn': 'Профайл засах'},
    'follow': {'en': 'Follow', 'mn': 'Дагах'},
    'followers': {'en': 'Followers', 'mn': 'Дагагчид'},
    'following': {'en': 'Following', 'mn': 'Дагаж буй'},
    'published_stories': {'en': 'Published Stories', 'mn': 'Нийтэлсэн түүхүүд'},
    'favorites': {'en': 'Favorites', 'mn': 'Дуртай'},
    'language': {'en': 'Language', 'mn': 'Хэл'},
    'select_language': {'en': 'Select language', 'mn': 'Хэл сонгох'},
    'english': {'en': 'English', 'mn': 'Англи'},
    'mongolian': {'en': 'Mongolian', 'mn': 'Монгол'},
    'settings': {'en': 'Settings', 'mn': 'Тохиргоо'},
    'app_language': {'en': 'App language', 'mn': 'Аппын хэл'},
    'ai_tools_preview': {'en': 'AI Tools Preview', 'mn': 'AI хэрэгслүүдийн урьдчилсан харагдац'},
    'explore': {'en': 'Explore', 'mn': 'Үзэх'},
    'filters': {'en': 'Filters', 'mn': 'Шүүлтүүр'},
    'select_genres_filter': {'en': 'Select genres to filter stories', 'mn': 'Түүхүүдийг шүүх төрлөө сонгоно уу'},
    'clear_all': {'en': 'Clear all', 'mn': 'Цэвэрлэх'},
    'apply_filters': {'en': 'Apply Filters', 'mn': 'Шүүлтүүр хэрэглэх'},
    'quote_copied': {'en': 'Quote copied to clipboard', 'mn': 'Ишлэлийг хууллаа'},
    'coming_soon': {'en': 'coming soon!', 'mn': 'удахгүй нэмэгдэнэ!'},
    'continue': {'en': 'Continue', 'mn': 'Үргэлжлүүлэх'},
    'skip_for_now': {'en': 'Skip for now', 'mn': 'Одоохондоо алгасах'},
    'genre_prompt_title': {'en': 'What kind of stories\ndo you love?', 'mn': 'Та ямар төрлийн\nтүүхүүдэд дуртай вэ?'},
    'genre_prompt_subtitle': {'en': "Pick a few genres you enjoy. We'll use this to personalize your recommendations.", 'mn': 'Дуртай хэдэн төрлөө сонгоорой. Ингэснээр танд тохирсон санал болголт хийнэ.'},
    'google_continue': {'en': 'Continue with Google', 'mn': 'Google-ээр үргэлжлүүлэх'},
    'apple_continue': {'en': 'Continue with Apple', 'mn': 'Apple-аар үргэлжлүүлэх'},
    'terms_text': {'en': 'By continuing, you agree to our Terms of Service and Privacy Policy.', 'mn': 'Үргэлжлүүлснээр та Үйлчилгээний нөхцөл болон Нууцлалын бодлогыг зөвшөөрнө.'},
    'or': {'en': 'or', 'mn': 'эсвэл'},
    'demo_google': {'en': 'Google sign-in not configured in demo.', 'mn': 'Демо горимд Google нэвтрэлт тохируулаагүй байна.'},
    'demo_apple': {'en': 'Apple sign-in not configured in demo.', 'mn': 'Демо горимд Apple нэвтрэлт тохируулаагүй байна.'},
    'notifications': {'en': 'Notifications', 'mn': 'Мэдэгдэл'},
    'filters_tooltip': {'en': 'Filters', 'mn': 'Шүүлтүүр'},
    'all': {'en': 'All', 'mn': 'Бүгд'},
    'quote_of_the_day': {'en': 'Quote of the Day', 'mn': 'Өдрийн ишлэл'},
    'copy': {'en': 'Copy', 'mn': 'Хуулах'},
    'save': {'en': 'Save', 'mn': 'Хадгалах'},
    'saved': {'en': 'Saved', 'mn': 'Хадгалсан'},
    'min_read': {'en': 'min read', 'mn': 'мин унших'},
    'read_now': {'en': 'Read Now', 'mn': 'Унших'},
    'draft': {'en': 'Draft', 'mn': 'Ноорог'},
    'published': {'en': 'Published', 'mn': 'Нийтэлсэн'},
    'in_review': {'en': 'In Review', 'mn': 'Хянагдаж буй'},
    'updated_ago': {'en': 'Updated 2h ago', 'mn': '2 цагийн өмнө шинэчлэгдсэн'},
    'continue_btn': {'en': 'Continue', 'mn': 'Үргэлжлүүлэх'},
    'drafts': {'en': 'Drafts', 'mn': 'Нооргууд'},
    'archived': {'en': 'Archived', 'mn': 'Архивласан'},
    'library_story': {'en': 'Library Story', 'mn': 'Сангийн түүх'},
    'published_story': {'en': 'Published Story', 'mn': 'Нийтэлсэн түүх'},
    'favorite': {'en': 'Favorite', 'mn': 'Дуртай'},
    'edit': {'en': 'Edit', 'mn': 'Засах'},
    'view': {'en': 'View', 'mn': 'Үзэх'},
    'reads': {'en': 'reads', 'mn': 'уншилт'},
    'demo_profile_bio': {'en': 'Storyteller • Dreamer • Coffee addict', 'mn': 'Түүх өгүүлэгч • Мөрөөдөгч • Кофенд дуртай'},
    'genres': {'en': 'Genres', 'mn': 'Төрлүүд'},
  };

  String tr(String key) {
    final entry = _t[key];
    if (entry == null) return key;
    return entry[languageCode] ?? entry['en'] ?? key;
  }

  String genre(String key) {
    const mn = {
      'All': 'Бүгд',
      'Fantasy': 'Уран зөгнөл',
      'Romance': 'Хайр дурлал',
      'Sci-Fi': 'Шинжлэх ухааны зөгнөл',
      'Mystery': 'Нууцлаг',
      'Thriller': 'Триллер',
      'Historical Fiction': 'Түүхэн уран зохиол',
      'Literary Fiction': 'Уран зохиол',
      'Self-Help': 'Хувь хүний хөгжил',
      'Horror': 'Аймшгийн',
      'Young Adult': 'Залууст зориулсан',
      'Non-Fiction': 'Үгэл зохиолын бус',
      'Biography': 'Намтар',
      'Poetry': 'Яруу найраг',
      'Adventure': 'Адал явдал',
      'Dystopian': 'Дистопи',
      'open': {'en': 'Open', 'mn': 'Нээх'},
    'idea_generator': {'en': 'Idea Generator', 'mn': 'Санаа үүсгэгч'},
    'ai_writing_assistant': {'en': 'AI Writing Assistant', 'mn': 'AI бичих туслах'},
    'plot_creator': {'en': 'Plot Creator', 'mn': 'Өгүүлэмж зохиогч'},
    'continue_my_story': {'en': 'Continue Story', 'mn': 'Түүх үргэлжлүүлэх'},
  };
    if (languageCode == 'mn') return (mn[key] ?? key) as String;
    return key;
  }
}

class _L10nDelegate extends LocalizationsDelegate<L10n> {
  const _L10nDelegate();
  @override
  bool isSupported(Locale locale) => ['en', 'mn'].contains(locale.languageCode);
  @override
  Future<L10n> load(Locale locale) async => L10n(locale);
  @override
  bool shouldReload(covariant LocalizationsDelegate<L10n> old) => false;
}

extension L10nX on BuildContext {
  L10n get l10n => L10n.of(this);
  String tr(String key) => L10n.of(this).tr(key);
}
