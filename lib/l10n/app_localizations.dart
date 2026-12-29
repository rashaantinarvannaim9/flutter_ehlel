import 'package:flutter/material.dart';

import '../state/story_models.dart' show AppNotice;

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
    'words': {'en': 'Words', 'mn': 'Үг'},
    'reading_time': {'en': 'Reading Time', 'mn': 'Унших хугацаа'},

    'discover_stories': {'en': 'Discover stories', 'mn': 'Түүхүүдийг судлах'},
    'search_hint': {'en': 'Search stories, authors, genres, quotes...', 'mn': 'Түүх, зохиогч, төрөл, ишлэл хайх...'},
    'browse_by_genre': {'en': 'Browse by Genre', 'mn': 'Төрлөөр үзэх'},
    'popular_authors': {'en': 'Popular Authors', 'mn': 'Алдартай зохиогчид'},
    'top_rated': {'en': 'Top Rated', 'mn': 'Өндөр үнэлгээтэй'},
    'editors_picks': {'en': "Editor's Picks", 'mn': 'Редакторын сонголт'},
    'new_releases': {'en': 'New Releases', 'mn': 'Шинэ нийтлэлүүд'},
    'popular_quotes': {'en': 'Popular Quotes', 'mn': 'Алдартай ишлэлүүд'},
    'recommended_for_you': {'en': 'Recommended for You', 'mn': 'Танд санал болгох'},

    'edit_profile': {'en': 'Edit Profile', 'mn': 'Профайл засах'},
    'follow': {'en': 'Follow', 'mn': 'Дагах'},
    'works': {'en': 'works', 'mn': 'зохиол'},
    'following': {'en': 'Following', 'mn': 'Дагаж буй'},
    'published_stories': {'en': 'Published Stories', 'mn': 'Нийтэлсэн түүхүүд'},
    'favorites': {'en': 'Favorites', 'mn': 'Дуртай'},
    'language': {'en': 'Language', 'mn': 'Хэл'},
    'select_language': {'en': 'Select language', 'mn': 'Хэл сонгох'},
    'english': {'en': 'English', 'mn': 'Англи'},
    'mongolian': {'en': 'Mongolian', 'mn': 'Монгол'},
    'settings': {'en': 'Settings', 'mn': 'Тохиргоо'},
    'app_language': {'en': 'App language', 'mn': 'Аппын хэл'},
    'ai_tools_preview': {'en': 'AI Tools', 'mn': 'AI хэрэгслүүд'},
    'explore': {'en': 'Explore', 'mn': 'Үзэх'},
    'filters': {'en': 'Filters', 'mn': 'Шүүлтүүр'},
    'select_genres_filter': {'en': 'Select genres to filter stories', 'mn': 'Түүхүүдийг шүүх төрлөө сонгоно уу'},
    'clear_all': {'en': 'Clear all', 'mn': 'Цэвэрлэх'},
    'apply_filters': {'en': 'Apply Filters', 'mn': 'Шүүлтүүр хэрэглэх'},
    'quote_copied': {'en': 'Quote copied to clipboard', 'mn': 'Ишлэлийг хууллаа'},
    'ai_hint_ideas': {'en': 'What should it be about? You can leave this empty.', 'mn': 'Юуны тухай байх вэ? Хоосон үлдээж болно.'},
    'ai_hint_improve': {'en': 'Paste the text you want to improve.', 'mn': 'Сайжруулах бичвэрээ энд тавина уу.'},
    'ai_hint_outline': {'en': 'Write your story idea in a sentence or two.', 'mn': 'Түүхийнхээ санааг нэг, хоёр өгүүлбэрээр бичнэ үү.'},
    'ai_hint_continue': {'en': 'Paste the end of your story.', 'mn': 'Түүхийнхээ сүүлийн хэсгийг энд тавина уу.'},
    'ai_note': {'en': 'Your text is sent to an AI service. 10 uses a day.', 'mn': 'Бичвэр тань AI үйлчилгээ рүү илгээгдэнэ. Өдөрт 10 удаа.'},
    'ai_note_short': {'en': 'The story is long, so only its last part is sent to the AI service. 10 uses a day.', 'mn': 'Түүх урт тул зөвхөн сүүлийн хэсэг нь AI үйлчилгээ рүү илгээгдэнэ. Өдөрт 10 удаа.'},
    'ai_run': {'en': 'Ask AI', 'mn': 'AI-аас асуух'},
    'ai_again': {'en': 'Try again', 'mn': 'Дахин оролдох'},
    'ai_thinking': {'en': 'Thinking...', 'mn': 'Бодож байна...'},
    'ai_copied': {'en': 'Copied', 'mn': 'Хууллаа'},
    'ai_insert': {'en': 'Add to story', 'mn': 'Түүхэнд оруулах'},
    'ai_new_story': {'en': 'Make a draft', 'mn': 'Ноорог болгох'},
    'ai_select_first': {'en': 'Select the part you want to improve first.', 'mn': 'Эхлээд сайжруулах хэсгээ сонгоно уу.'},
    'ai_needs_text': {'en': 'Write something first.', 'mn': 'Эхлээд бичвэрээ оруулна уу.'},
    'ai_too_long': {'en': 'This text is too long. Use up to 12,000 characters.', 'mn': 'Бичвэр хэт урт байна. 12,000 тэмдэгт хүртэл байх ёстой.'},
    'ai_not_ready': {'en': 'AI is not ready yet.', 'mn': 'AI хараахан бэлэн болоогүй байна.'},
    'ai_sign_in': {'en': 'Please sign in again.', 'mn': 'Дахин нэвтэрнэ үү.'},
    'ai_user_limit': {'en': 'You have used today\'s 10 tries. Come back tomorrow.', 'mn': 'Өнөөдрийн 10 удаагийн эрх дууслаа. Маргааш дахин ороорой.'},
    'ai_app_limit': {'en': 'AI has reached its limit for today. Come back tomorrow.', 'mn': 'AI өнөөдрийн хязгаартаа хүрлээ. Маргааш дахин ороорой.'},
    'ai_busy': {'en': 'AI is busy. Try again in a minute.', 'mn': 'AI завгүй байна. Нэг минутын дараа дахин оролдоно уу.'},
    'ai_refused': {'en': 'AI could not answer this text.', 'mn': 'AI энэ бичвэрт хариулах боломжгүй байна.'},
    'ai_failed': {'en': 'AI did not answer. Try again.', 'mn': 'AI хариулсангүй. Дахин оролдоно уу.'},
    'cover_title': {'en': 'Choose a cover', 'mn': 'Хавтас сонгох'},
    'cover_upload': {'en': 'Upload your own picture', 'mn': 'Өөрийн зураг оруулах'},
    'cover_failed': {'en': 'The cover could not be uploaded. Try again.', 'mn': 'Хавтсыг илгээж чадсангүй. Дахин оролдоно уу.'},
    'no_notifications_hint': {'en': 'Likes, comments, new followers and new stories by people you follow appear here.', 'mn': 'Лайк, сэтгэгдэл, шинэ дагагч болон дагаж буй хүний тань шинэ зохиол энд гарна.'},
    'followers': {'en': 'followers', 'mn': 'дагагч'},
    'share': {'en': 'Share', 'mn': 'Хуваалцах'},
    'link_copied': {'en': 'Link copied. Anyone can read the story with it.', 'mn': 'Холбоосыг хууллаа. Хэн ч энэ холбоосоор зохиолыг унших боломжтой.'},
    'story_unavailable': {'en': 'This story is not available.', 'mn': 'Энэ зохиол одоо байхгүй байна.'},
    'story_unavailable_hint': {'en': 'The author may have deleted it or made it a draft again.', 'mn': 'Зохиолч нь устгасан эсвэл буцаагаад ноорог болгосон байж магадгүй.'},
    'shared_title': {'en': 'Read more stories and write your own on DREAMINK.', 'mn': 'DREAMINK дээр өөр олон зохиол уншиж, өөрөө бичээрэй.'},
    'shared_join': {'en': 'Join for free', 'mn': 'Үнэгүй бүртгүүлэх'},
    'chapters': {'en': 'Chapters', 'mn': 'Бүлгүүд'},
    'add_chapter': {'en': 'Add a chapter', 'mn': 'Бүлэг нэмэх'},
    'chapter_name': {'en': 'Chapter name', 'mn': 'Бүлгийн нэр'},
    'chapters_not_ready': {'en': 'Chapters are not ready yet.', 'mn': 'Бүлэг нэмэх хараахан бэлэн болоогүй байна.'},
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
    'saved_quotes': {'en': 'Saved quotes', 'mn': 'Хадгалсан ишлэл'},
    'no_saved_quotes': {'en': 'Tap Save on a daily quote to keep it here.', 'mn': 'Өдрийн ишлэл дээр «Хадгалах» дарвал энд цугларна.'},
    'more_quotes': {'en': 'More quotes', 'mn': 'Бусад ишлэл'},
    'streak_title': {'en': 'Read every day', 'mn': 'Өдөр бүр уншъя'},
    'streak_start': {'en': 'Read a story', 'mn': 'Зохиол уншаарай'},
    'streak_counted': {'en': 'Reading counted for today.', 'mn': 'Өнөөдрийн уншлага тооцогдлоо.'},
    'streak_days': {'en': 'day streak', 'mn': 'өдөр дараалан'},
    'streak_best': {'en': 'Best streak', 'mn': 'Хамгийн урт'},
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
    'appearance': {'en': 'Appearance', 'mn': 'Харагдах байдал'},
    'theme_light': {'en': 'Light', 'mn': 'Цайвар'},
    'theme_dark': {'en': 'Dark', 'mn': 'Бараан'},
    'theme_system': {'en': 'System', 'mn': 'Систем'},
    'text_size': {'en': 'Text size', 'mn': 'Үсгийн хэмжээ'},
    'classic_tale': {'en': 'Mongolian short stories', 'mn': 'Монгол өгүүллэг'},
    'classic_folk': {'en': 'Folk tales', 'mn': 'Ардын үлгэр, домог'},
    'classic_world': {'en': 'World classics', 'mn': 'Дэлхийн сонгодог'},
    'classic_poem': {'en': 'Mongolian poetry', 'mn': 'Монгол яруу найраг'},
    'source_archive': {'en': 'Public domain. Text: Wikisource.', 'mn': 'Нийтийн өмч. Эх бичвэр: Wikisource.'},
    'source_retold': {'en': 'Folk tale, retold by DREAMINK.', 'mn': 'Ардын үлгэр. DREAMINK-ийн найруулга.'},
    'source_abridged': {'en': 'Public domain. Translated and shortened by DREAMINK.', 'mn': 'Нийтийн өмч. DREAMINK-ийн товчилсон орчуулга.'},
    'source_translated': {'en': 'Public domain. Translated by DREAMINK.', 'mn': 'Нийтийн өмч. DREAMINK-ийн орчуулга.'},
    'previous': {'en': 'Previous', 'mn': 'Өмнөх'},
    'next_chapter': {'en': 'Next chapter', 'mn': 'Дараагийн бүлэг'},
    'finish': {'en': 'Finish', 'mn': 'Дуусгах'},
    'untitled': {'en': 'Untitled', 'mn': 'Гарчиггүй'},
    'font': {'en': 'Font', 'mn': 'Фонт'},
    'text_style': {'en': 'Text style', 'mn': 'Бичвэрийн хэв маяг'},
    'style_normal': {'en': 'Normal', 'mn': 'Энгийн'},
    'style_heading_1': {'en': 'Heading 1', 'mn': 'Гарчиг 1'},
    'style_heading_2': {'en': 'Heading 2', 'mn': 'Гарчиг 2'},
    'style_heading_3': {'en': 'Heading 3', 'mn': 'Гарчиг 3'},
    'size_smaller': {'en': 'Smaller', 'mn': 'Жижигрүүлэх'},
    'size_larger': {'en': 'Larger', 'mn': 'Томруулах'},
    'bold': {'en': 'Bold', 'mn': 'Тод'},
    'italic': {'en': 'Italic', 'mn': 'Налуу'},
    'underline': {'en': 'Underline', 'mn': 'Доогуур зураас'},
    'strikethrough': {'en': 'Strikethrough', 'mn': 'Дундуур зураас'},
    'text_color': {'en': 'Text color', 'mn': 'Үсгийн өнгө'},
    'highlight': {'en': 'Highlight', 'mn': 'Тодруулагч'},
    'color_none': {'en': 'Default color', 'mn': 'Үндсэн өнгө'},
    'align_left': {'en': 'Align left', 'mn': 'Зүүн тийш'},
    'align_center': {'en': 'Center', 'mn': 'Голлуулах'},
    'align_right': {'en': 'Align right', 'mn': 'Баруун тийш'},
    'align_justify': {'en': 'Justify', 'mn': 'Хоёр талд тэгшлэх'},
    'bullet_list': {'en': 'Bullets', 'mn': 'Цэгтэй жагсаалт'},
    'number_list': {'en': 'Numbering', 'mn': 'Дугаартай жагсаалт'},
    'quote_block': {'en': 'Quote', 'mn': 'Ишлэл'},
    'indent_less': {'en': 'Decrease indent', 'mn': 'Догол багасгах'},
    'indent_more': {'en': 'Increase indent', 'mn': 'Догол нэмэх'},
    'clear_format': {'en': 'Clear formatting', 'mn': 'Хэлбэржүүлэлт арилгах'},
    'undo': {'en': 'Undo', 'mn': 'Буцаах'},
    'redo': {'en': 'Redo', 'mn': 'Дахин хийх'},
    'characters': {'en': 'Characters', 'mn': 'Тэмдэгт'},
    'docx_open': {
      'en': 'Open Word file (.docx)',
      'mn': 'Word файл нээх (.docx)',
    },
    'docx_save': {
      'en': 'Save as Word file (.docx)',
      'mn': 'Word файлаар хадгалах (.docx)',
    },
    'docx_saved': {
      'en': 'Word file saved',
      'mn': 'Word файл хадгалагдлаа',
    },
    'docx_open_failed': {
      'en': 'Could not open this file. It must be a .docx file; save older .doc files as .docx in Word first.',
      'mn': 'Энэ файлыг нээж чадсангүй. .docx файл байх ёстой. Хуучин .doc файлыг Word дээр .docx болгож хадгалаарай.',
    },
    'docx_save_failed': {
      'en': 'Could not save the Word file.',
      'mn': 'Word файл хадгалж чадсангүй.',
    },
    'docx_skipped': {
      'en': 'Pictures were left out and tables became plain text.',
      'mn': 'Зураг орхигдож, хүснэгт энгийн текст болсон.',
    },
    'story_too_big': {
      'en': 'Not enough storage in this browser. The story was not saved.',
      'mn': 'Энэ browser-ийн санах ой дүүрсэн тул түүх хадгалагдсангүй.',
    },
    'more': {
      'en': 'More',
      'mn': 'Бусад',
    },
    'rate_title': {
      'en': 'How was this story?',
      'mn': 'Энэ зохиол ямар байсан бэ?',
    },
    'rate_hint': {
      'en': 'Tap a star to rate',
      'mn': 'Од дарж үнэлээрэй',
    },
    'your_rating': {
      'en': 'Your rating',
      'mn': 'Таны үнэлгээ',
    },
    'like': {
      'en': 'Like',
      'mn': 'Таалагдлаа',
    },
    'add_to_profile': {
      'en': 'Add to profile',
      'mn': 'Профайлд нэмэх',
    },
    'on_profile': {
      'en': 'On your profile',
      'mn': 'Профайлд байгаа',
    },
    'remove_from_profile': {
      'en': 'Remove from profile',
      'mn': 'Профайлаас хасах',
    },
    'profile_added': {
      'en': 'Added to your favorite works',
      'mn': 'Миний дуртай зохиолд нэмэгдлээ',
    },
    'profile_removed': {
      'en': 'Removed from your profile',
      'mn': 'Профайлаас хасагдлаа',
    },
    'my_favorite_works': {
      'en': 'My favorite works',
      'mn': 'Миний дуртай зохиол',
    },
    'favorite_works_empty': {
      'en': 'Open a story and tap “Add to profile” to show it here.',
      'mn': 'Зохиол уншаад «Профайлд нэмэх» товч дарвал энд харагдана.',
    },
    'comments': {
      'en': 'Comments',
      'mn': 'Сэтгэгдэл',
    },
    'comment_hint': {
      'en': 'Write a comment...',
      'mn': 'Сэтгэгдлээ бичээрэй...',
    },
    'comment_send': {
      'en': 'Send',
      'mn': 'Илгээх',
    },
    'comments_local': {
      'en': 'Comments are only visible on this device for now.',
      'mn': 'Сэтгэгдэл одоогоор зөвхөн энэ төхөөрөмж дээр харагдана.',
    },
    'feedback_failed': {
      'en': 'Could not save. Browser storage may be full.',
      'mn': 'Хадгалж чадсангүй. Browser-ийн санах ой дүүрсэн байж магадгүй.',
    },
    'community_stories': {
      'en': 'New from our writers',
      'mn': 'Хэрэглэгчдийн зохиол',
    },
    'favorite_works': {
      'en': 'Favorite works',
      'mn': 'Дуртай зохиол',
    },
    'nothing_here': {
      'en': 'Nothing here yet',
      'mn': 'Одоогоор алга',
    },
    'load_failed': {
      'en': 'Could not load. Check your internet connection.',
      'mn': 'Ачаалж чадсангүй. Интернэт холболтоо шалгаарай.',
    },
    'retry': {
      'en': 'Try again',
      'mn': 'Дахин оролдох',
    },
    'comments_public': {
      'en': 'Everyone can see your comment.',
      'mn': 'Сэтгэгдэл бүх хүнд харагдана.',
    },
    'sync_failed': {
      'en': 'Could not update. Showing what is saved on this device.',
      'mn': 'Шинэчилж чадсангүй. Энэ төхөөрөмж дээр хадгалснаа харуулж байна.',
    },
    'send_failed': {
      'en': 'Not saved. Check your internet connection.',
      'mn': 'Хадгалагдсангүй. Интернэт холболтоо шалгаарай.',
    },
    'push_failed': {
      'en': 'Your story is saved on this device and will be sent when you are back online.',
      'mn': 'Зохиол энэ төхөөрөмж дээр хадгалагдсан. Интернэт орж ирмэгц серверт илгээнэ.',
    },
    'publish_waiting': {
      'en': 'Saved here. It will be published when you are back online.',
      'mn': 'Энд хадгалагдлаа. Интернэт орж ирмэгц нийтлэгдэнэ.',
    },
    'saved_here': {
      'en': 'Saved on this device',
      'mn': 'Энэ төхөөрөмжид хадгалсан',
    },
    'username_taken': {
      'en': 'This username is taken. Try another.',
      'mn': 'Энэ хэрэглэгчийн нэр эзэнтэй байна. Өөр нэр сонгоорой.',
    },
    'auth_wrong': {
      'en': 'Wrong email or password.',
      'mn': 'И-мэйл эсвэл нууц үг буруу байна.',
    },
    'auth_unconfirmed': {
      'en': 'Confirm your email first. We sent you a link.',
      'mn': 'Эхлээд и-мэйлээ баталгаажуулаарай. Танд холбоос илгээсэн.',
    },
    'auth_exists': {
      'en': 'This email already has an account. Sign in instead.',
      'mn': 'Энэ и-мэйл бүртгэлтэй байна. Нэвтрэх хэсгээр ороорой.',
    },
    'auth_weak': {
      'en': 'This password is too weak. Use a longer one.',
      'mn': 'Нууц үг хэт сул байна. Илүү урт нууц үг сонгоорой.',
    },
    'auth_same_password': {
      'en': 'Choose a password you have not used.',
      'mn': 'Хуучнаасаа өөр нууц үг сонгоорой.',
    },
    'auth_rate': {
      'en': 'Too many tries. Wait a while and try again.',
      'mn': 'Хэт олон удаа оролдлоо. Түр хүлээгээд дахин оролдоорой.',
    },
    'auth_failed': {
      'en': 'Could not sign in. Check your internet connection.',
      'mn': 'Болсонгүй. Интернэт холболтоо шалгаад дахин оролдоорой.',
    },
    'auth_link_failed': {
      'en': 'This link has expired or was already used.',
      'mn': 'Энэ холбоосын хугацаа дууссан эсвэл ашиглагдсан байна.',
    },
    'confirm_title': {
      'en': 'Check your email',
      'mn': 'И-мэйлээ шалгаарай',
    },
    'confirm_body': {
      'en': 'We sent you a link. Open it to confirm your account, then sign in.',
      'mn': 'Танд холбоос илгээлээ. Холбоосыг нээж бүртгэлээ баталгаажуулаад нэвтэрнэ үү.',
    },
    'forgot_password': {
      'en': 'Forgot password?',
      'mn': 'Нууц үгээ мартсан уу?',
    },
    'reset_needs_email': {
      'en': 'Enter your email first.',
      'mn': 'Эхлээд и-мэйлээ бичнэ үү.',
    },
    'reset_title': {
      'en': 'Check your email',
      'mn': 'И-мэйлээ шалгаарай',
    },
    'reset_body': {
      'en': 'If this email has an account, we sent a link to set a new password.',
      'mn': 'Энэ и-мэйл бүртгэлтэй бол шинэ нууц үг тохируулах холбоос очсон.',
    },
    'new_password': {
      'en': 'New password',
      'mn': 'Шинэ нууц үг',
    },
    'password_changed': {
      'en': 'Password changed',
      'mn': 'Нууц үг солигдлоо',
    },
    'ok': {
      'en': 'OK',
      'mn': 'Ойлголоо',
    },
    'body_hint': {'en': 'Once upon a time...', 'mn': 'Эрт урьд цагт...'},
    'publish': {'en': 'Publish', 'mn': 'Нийтлэх'},
    'unpublish': {'en': 'Move to drafts', 'mn': 'Ноорог болгох'},
    'publish_needs_text': {'en': 'Add a title and some text first.', 'mn': 'Эхлээд гарчиг, бичвэрээ оруулна уу.'},
    'publish_done_online': {'en': 'Published. Everyone can read it now.', 'mn': 'Нийтэллээ. Одоо бүх хүн унших боломжтой.'},
    'publish_done': {'en': 'Published. It now appears in search on this device.', 'mn': 'Нийтэллээ. Одоогоор зөвхөн энэ төхөөрөмж дээр харагдана.'},
    'unpublish_done': {'en': 'Moved to drafts.', 'mn': 'Ноорог руу шилжүүллээ.'},
    'delete': {'en': 'Delete', 'mn': 'Устгах'},
    'cancel': {'en': 'Cancel', 'mn': 'Болих'},
    'delete_title': {'en': 'Delete this story?', 'mn': 'Энэ түүхийг устгах уу?'},
    'delete_body': {'en': 'It cannot be recovered.', 'mn': 'Устгасны дараа сэргээх боломжгүй.'},
    'no_results': {'en': 'Nothing found', 'mn': 'Юу ч олдсонгүй'},
    'no_results_hint': {'en': 'Try another word or clear the filters.', 'mn': 'Өөр үгээр хайх эсвэл шүүлтүүрээ цэвэрлээрэй.'},
    'results': {'en': 'results', 'mn': 'үр дүн'},
    'no_notifications': {'en': 'No notifications yet.', 'mn': 'Одоогоор мэдэгдэл алга.'},
    'no_drafts': {'en': 'No drafts yet. Your writing is saved here automatically.', 'mn': 'Ноорог алга. Бичсэн зүйл тань энд автоматаар хадгалагдана.'},
    'my_stories': {'en': 'My stories', 'mn': 'Миний түүх'},
    'empty_saved': {'en': 'Nothing saved yet', 'mn': 'Хадгалсан түүх алга'},
    'empty_saved_hint': {'en': 'Tap the bookmark on a story to keep it here.', 'mn': 'Түүхийн хавчуурга дээр дарвал энд хадгалагдана.'},
    'empty_favorites': {'en': 'No favorites yet', 'mn': 'Дуртай түүх алга'},
    'empty_favorites_hint': {'en': 'Tap the heart on a story you love.', 'mn': 'Таалагдсан түүхийнхээ зүрхэн дээр дараарай.'},
    'empty_mine': {'en': 'You have not written a story yet', 'mn': 'Та түүх бичээгүй байна'},
    'empty_mine_hint': {'en': 'Start with a single sentence.', 'mn': 'Ганц өгүүлбэрээс эхлээрэй.'},
    'bio': {'en': 'About you', 'mn': 'Өөрийн тухай'},
    'bio_hint': {'en': 'A sentence about yourself', 'mn': 'Өөрийнхөө тухай нэг өгүүлбэр'},
    'nickname': {'en': 'Nickname', 'mn': 'Хоч нэр'},
    'nickname_hint': {'en': 'The name others see', 'mn': 'Бусдад харагдах нэр'},
    'nickname_required': {'en': 'Enter a nickname', 'mn': 'Хоч нэрээ оруулна уу'},
    'username': {'en': 'Username', 'mn': 'Хэрэглэгчийн нэр'},
    'username_invalid': {
      'en': 'Use 3–20 letters a–z, numbers, dots or underscores',
      'mn': '3–20 тэмдэгт: латин үсэг, тоо, цэг эсвэл доогуур зураас',
    },
    'favorite_book': {'en': 'Favorite book', 'mn': 'Дуртай ном'},
    'favorite_book_hint': {'en': 'Title of the book', 'mn': 'Номын нэр'},
    'change_photo': {'en': 'Change photo', 'mn': 'Зураг солих'},
    'remove_photo': {'en': 'Remove photo', 'mn': 'Зураг хасах'},
    'photo_failed': {
      'en': 'Could not open this image. Try a JPG or PNG.',
      'mn': 'Энэ зургийг нээж чадсангүй. JPG эсвэл PNG зураг сонгоорой.',
    },
    'photo_too_big': {'en': 'This image is too large.', 'mn': 'Зураг хэт том байна.'},
    'profile_save_failed': {
      'en': 'Could not save. Try a smaller photo.',
      'mn': 'Хадгалж чадсангүй. Жижиг зураг сонгоод үзээрэй.',
    },
    'bio_empty': {'en': 'Add a few words about yourself.', 'mn': 'Өөрийнхөө тухай товч бичээрэй.'},
    'activity': {'en': 'Activity', 'mn': 'Идэвх'},
    'stories_written': {'en': 'Stories written', 'mn': 'Бичсэн түүх'},
    'words_written': {'en': 'Words written', 'mn': 'Бичсэн үг'},
    'reading_now': {'en': 'Reading now', 'mn': 'Уншиж байгаа'},
    'finished_reading': {'en': 'Finished', 'mn': 'Уншиж дуусгасан'},
    'collection': {'en': 'Collection', 'mn': 'Цуглуулга'},
    'followed_authors': {'en': 'Followed authors', 'mn': 'Дагасан зохиолчид'},
    'no_followed': {'en': 'You are not following any authors yet.', 'mn': 'Та одоогоор зохиолч дагаагүй байна.'},
    'sign_out': {'en': 'Sign out', 'mn': 'Гарах'},
    'sign_out_title': {'en': 'Sign out?', 'mn': 'Бүртгэлээсээ гарах уу?'},
    'sign_out_body_online': {'en': 'Your stories will be here when you sign in again.', 'mn': 'Дахин нэвтрэхэд түүхүүд тань хэвээрээ байна.'},
    'sign_out_body': {'en': 'Your stories stay on this device.', 'mn': 'Бичсэн түүхүүд тань энэ төхөөрөмж дээр үлдэнэ.'},
    'to_light_mode': {'en': 'Switch to light mode', 'mn': 'Цайвар горим'},
    'to_dark_mode': {'en': 'Switch to dark mode', 'mn': 'Бараан горим'},
    'genres': {'en': 'Genres', 'mn': 'Төрлүүд'},
  };

  String tr(String key) {
    final entry = _t[key];
    if (entry == null) return key;
    return entry[languageCode] ?? entry['en'] ?? key;
  }

  String part(int number) => isMn ? '$number-р бүлэг' : 'Chapter $number';
  String parts(int count) => isMn ? '$count бүлэг' : '$count chapters';

  String notice(AppNotice notice) {
    final name = notice.actorName ?? '';
    final title = '«${notice.title}»';
    final total = notice.total;
    if (isMn) {
      final readers = total == 1 ? 'Нэг уншигч' : '$total уншигч';
      return switch (notice.kind) {
        'like' => '$readers $title зохиолд тань лайк дарлаа',
        'rating' => '$readers $title зохиолыг тань үнэллээ',
        'comment' => '$name $title зохиолд тань сэтгэгдэл бичлээ',
        'follow' => '$name таныг дагалаа',
        _ when notice.part != null => '$name $title номын ${notice.part}-р бүлгийг нийтэллээ',
        _ => '$name шинэ зохиол нийтэллээ: $title',
      };
    }
    final readers = total == 1 ? 'A reader' : '$total readers';
    return switch (notice.kind) {
      'like' => '$readers liked $title',
      'rating' => '$readers rated $title',
      'comment' => '$name commented on $title',
      'follow' => '$name followed you',
      _ when notice.part != null => '$name published ${part(notice.part!)} of $title',
      _ => '$name published a new story: $title',
    };
  }

  String ago(DateTime time) {
    final passed = DateTime.now().difference(time);
    if (passed.inMinutes < 1) return isMn ? 'Саяхан' : 'Just now';
    if (passed.inHours < 1) {
      return isMn ? '${passed.inMinutes} минутын өмнө' : '${passed.inMinutes} min ago';
    }
    if (passed.inDays < 1) return isMn ? '${passed.inHours} цагийн өмнө' : '${passed.inHours} h ago';
    if (passed.inDays < 7) return isMn ? '${passed.inDays} өдрийн өмнө' : '${passed.inDays} d ago';
    final day = time.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${day.year}.${two(day.month)}.${two(day.day)}';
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
      'Folk Tale': 'Үлгэр, домог',
      'Adventure': 'Адал явдал',
      'Dystopian': 'Дистопи',
    };
    if (languageCode == 'mn') return mn[key] ?? key;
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
