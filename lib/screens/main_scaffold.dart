import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../l10n/locale_provider.dart';
import '../models/discover_models.dart';
import '../services/story_files.dart';
import '../state/story_store.dart';
import '../theme/app_theme.dart';
import '../widgets/book_cover.dart';
import '../widgets/common_widgets.dart';
import '../widgets/daily_cards.dart';
import '../widgets/story_feedback.dart';
import 'discover_screen.dart';
import 'ai_screen.dart';
import 'edit_profile_screen.dart';
import 'story_editor_screen.dart';
import 'notifications_screen.dart';
import 'story_list_screen.dart';
import 'story_reader_screen.dart';

enum LibraryTab { saved, favorites, mine }

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key, this.onSignOut, this.storyId});

  final VoidCallback? onSignOut;

  /// Холбоосоор ирсэн бол шууд нээх зохиол
  final String? storyId;

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _currentIndex = 1; // Start at Discover (index 1)
  LibraryTab _libraryTab = LibraryTab.saved;

  late final StoryStore _store = context.read<StoryStore>();
  late final StreamSubscription<String> _errors;

  /// Өөр апп руу яваад буцаж ирэхэд шинэ мэдэгдэл харагдана.
  late final _lifecycle = AppLifecycleListener(onResume: _store.refreshIfOld);

  @override
  void initState() {
    super.initState();
    _errors = _store.errors.listen((key) {
      if (mounted) showMessage(context, context.tr(key));
    });
    _lifecycle;
    if (widget.storyId case final id?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(openStoryById(context, id));
      });
    }
  }

  @override
  void dispose() {
    _errors.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _open(int index) {
    setState(() => _currentIndex = index);
    _store.refreshIfOld();
  }

  void _openLibrary(LibraryTab tab) => setState(() {
    _libraryTab = tab;
    _currentIndex = 3;
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _currentIndex,
          children: [
            HomePage(onOpenLibrary: _openLibrary),
            const DiscoverScreen(),
            const WriteScreen(),
            LibraryScreen(
              tab: _libraryTab,
              onTabChanged: (tab) => setState(() => _libraryTab = tab),
              onDiscover: () => _open(1),
            ),
            ProfileScreen(onOpenLibrary: _openLibrary, onSignOut: widget.onSignOut),
          ],
        ),
      ),
      bottomNavigationBar: DreaminkBottomNavBar(currentIndex: _currentIndex, onTap: _open),
    );
  }
}

/// Хуудас бүрийн нийтлэг гүйдэг бүтэц
class _Page extends StatelessWidget {
  const _Page({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const BouncingScrollPhysics(),
    padding: const EdgeInsets.only(bottom: 32),
    children: children,
  );
}

/// Өөрийн бичсэн түүхийн хавтас. Дарахад засварлагч нээгдэнэ.
class _OwnStoryTile extends StatelessWidget {
  const _OwnStoryTile({required this.story, required this.width});

  final UserStory story;
  final double width;

  @override
  Widget build(BuildContext context) => BookTile(
    story: context.read<StoryStore>().itemOf(story),
    width: width,
    showAuthor: false,
    meta: MetaText(
      [
        if (context.read<StoryStore>().isBook(story)) context.l10n.part(story.part),
        context.tr(story.published ? 'published' : 'draft'),
      ].join(' · '),
    ),
    onTap: () => openEditor(context, story),
  );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.onOpenLibrary});

  final ValueChanged<LibraryTab> onOpenLibrary;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoryStore>();
    final reading = store.reading;
    final own = store.userStories;

    return _Page(
      children: [
        ScreenHeader(
          action: const NotificationBell(),
          eyebrow: _getGreeting(context),
          title: context.tr('your_library_awaits'),
        ),
        const _Card(child: StreakRow()),
        if (reading.isNotEmpty) ...[
          SectionHeader(
            title: context.tr('continue_reading'),
            actionLabel: context.tr('see_all'),
            onActionTap: () => openStoryList(context, context.tr('continue_reading'), reading),
          ),
          HorizontalRail(
            children: [
              for (final story in reading.take(8))
                BookTile(
                  story: story,
                  width: 140,
                  progress: store.positionOf(story.id)!.progress,
                  meta: MetaText(
                    '${(store.positionOf(story.id)!.progress * 100).round()}'
                    '${context.tr('read_percent')}',
                  ),
                  onTap: () => openStory(context, story),
                ),
            ],
          ),
        ] else ...[
          SectionHeader(
            title: context.tr('recommended_for_you'),
            actionLabel: context.tr('see_all'),
            onActionTap: () => openStoryList(
              context,
              context.tr('recommended_for_you'),
              DiscoverSampleData.recommendedStories,
            ),
          ),
          HorizontalRail(
            children: [
              for (final story in DiscoverSampleData.recommendedStories)
                BookTile(
                  story: story,
                  width: 140,
                  meta: MetaText(story.authorName),
                  onTap: () => openStory(context, story),
                ),
            ],
          ),
        ],
        if (own.isNotEmpty) ...[
          SectionHeader(
            title: context.tr('your_stories'),
            actionLabel: context.tr('manage'),
            onActionTap: () => onOpenLibrary(LibraryTab.mine),
          ),
          HorizontalRail(
            children: [for (final story in own.take(8)) _OwnStoryTile(story: story, width: 140)],
          ),
        ],
        SectionHeader(title: context.tr('quick_actions'), showAction: false),
        _ActionRow(
          icon: Icons.add_rounded,
          title: context.tr('new_story'),
          subtitle: context.tr('start_writing'),
          onTap: () => openEditor(context),
        ),
        _ActionRow(
          icon: Icons.bookmark_outline_rounded,
          title: context.tr('library'),
          subtitle: context.tr('all_stories_one_place').replaceAll('\n', ' '),
          onTap: () => onOpenLibrary(LibraryTab.saved),
        ),
      ],
    );
  }

  String _getGreeting(BuildContext context) {
    final hour = DateTime.now().hour;
    if (hour < 12) return context.tr('good_morning');
    if (hour < 17) return context.tr('good_afternoon');
    return context.tr('good_evening');
  }
}

class WriteScreen extends StatelessWidget {
  const WriteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoryStore>();
    final drafts = store.userStories.where((story) => !story.published).toList();

    return _Page(
      children: [
        ScreenHeader(
          eyebrow: context.tr('start_a_new_story'),
          title: context.tr('let_imagination_flow'),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _BlankPageCard(onTap: () => openEditor(context)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: OutlinedButton.icon(
            onPressed: () => openWordFile(context),
            style: OutlinedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.surface,
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.upload_file_rounded, size: 20),
            label: Text(context.tr('docx_open')),
          ),
        ),
        SectionHeader(title: context.tr('your_drafts'), showAction: false),
        if (drafts.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              context.tr('no_drafts'),
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.68),
              ),
            ),
          ),
        for (final story in drafts)
          StoryRow(
            cover: store.itemOf(story).coverImageUrl,
            title: story.title,
            genre: story.genre,
            meta: [
              if (store.isBook(story)) context.l10n.part(story.part),
              '${story.words} ${context.tr('words').toLowerCase()}',
            ].join(' · '),
            onTap: () => openEditor(context, story),
          ),
        if (aiEnabled) ...[
          SectionHeader(title: context.tr('ai_writing_tools'), showAction: false),
          for (final tool in DiscoverSampleData.aiTools)
            AIToolRow(tool: tool, onTap: () => openAiTool(context, tool)),
        ],
      ],
    );
  }
}

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({
    super.key,
    required this.tab,
    required this.onTabChanged,
    required this.onDiscover,
  });

  final LibraryTab tab;
  final ValueChanged<LibraryTab> onTabChanged;
  final VoidCallback onDiscover;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoryStore>();
    final labels = {
      LibraryTab.saved: context.tr('saved'),
      LibraryTab.favorites: context.tr('favorites'),
      LibraryTab.mine: context.tr('my_stories'),
    };
    final stories = tab == LibraryTab.saved ? store.bookmarks : store.favorites;
    final own = store.userStories;
    final isEmpty = tab == LibraryTab.mine ? own.isEmpty : stories.isEmpty;
    final emptyKey = switch (tab) {
      LibraryTab.saved => 'empty_saved',
      LibraryTab.favorites => 'empty_favorites',
      LibraryTab.mine => 'empty_mine',
    };

    return _Page(
      children: [
        ScreenHeader(
          eyebrow: context.tr('your_collection'),
          title: context.tr('all_stories_one_place'),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: SegmentedButton<LibraryTab>(
            showSelectedIcon: false,
            segments: [
              for (final entry in labels.entries)
                ButtonSegment(value: entry.key, label: Text(entry.value, maxLines: 1)),
            ],
            selected: {tab},
            onSelectionChanged: (value) => onTabChanged(value.first),
          ),
        ),
        if (isEmpty)
          EmptyStateWidget(
            icon: tab == LibraryTab.mine ? Icons.edit_rounded : Icons.auto_stories_rounded,
            title: context.tr(emptyKey),
            subtitle: context.tr('${emptyKey}_hint'),
            actionLabel: context.tr(tab == LibraryTab.mine ? 'start_writing' : 'discover'),
            onActionTap: tab == LibraryTab.mine ? () => openEditor(context) : onDiscover,
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: tab != LibraryTab.mine
                ? StoryGrid(stories: stories)
                : LayoutBuilder(
                    builder: (context, box) => Wrap(
                      spacing: 16,
                      runSpacing: 24,
                      children: [
                        for (final story in own)
                          _OwnStoryTile(story: story, width: (box.maxWidth - 32) / 3 - 0.01),
                      ],
                    ),
                  ),
          ),
      ],
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.onOpenLibrary, this.onSignOut});

  final ValueChanged<LibraryTab> onOpenLibrary;
  final VoidCallback? onSignOut;

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('sign_out_title')),
        content: Text(
          context.tr(
            context.read<StoryStore>().cloud == null ? 'sign_out_body' : 'sign_out_body_online',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('sign_out')),
          ),
        ],
      ),
    );
    if (confirmed == true) onSignOut!();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoryStore>();
    final own = store.userStories;
    final words = own.fold(0, (sum, story) => sum + story.words);
    final finished = store.finishedCount;

    return _Page(
      children: [
        const ScreenHeader(),
        const _ProfileCard(),
        SectionHeader(title: context.tr('my_favorite_works'), showAction: false),
        const _FavoriteWorks(),
        SectionHeader(title: context.tr('activity'), showAction: false),
        _Card(
          child: Column(
            children: [
              _StatPair(
                left: _Stat(value: '${own.length}', label: context.tr('stories_written')),
                right: _Stat(value: '$words', label: context.tr('words_written')),
              ),
              const Divider(),
              _StatPair(
                left: _Stat(
                  value: '${store.reading.length - finished}',
                  label: context.tr('reading_now'),
                ),
                right: _Stat(value: '$finished', label: context.tr('finished_reading')),
              ),
              const Divider(),
              const StreakRow(),
            ],
          ),
        ),
        SectionHeader(title: context.tr('collection'), showAction: false),
        _Card(
          child: Column(
            children: [
              _CountRow(
                icon: Icons.edit_outlined,
                label: context.tr('my_stories'),
                count: own.length,
                onTap: () => onOpenLibrary(LibraryTab.mine),
              ),
              const Divider(indent: 56),
              _CountRow(
                icon: Icons.bookmark_outline_rounded,
                label: context.tr('saved'),
                count: store.bookmarks.length,
                onTap: () => onOpenLibrary(LibraryTab.saved),
              ),
              const Divider(indent: 56),
              _CountRow(
                icon: Icons.favorite_border_rounded,
                label: context.tr('favorites'),
                count: store.favorites.length,
                onTap: () => onOpenLibrary(LibraryTab.favorites),
              ),
              const Divider(indent: 56),
              _CountRow(
                icon: Icons.format_quote_rounded,
                label: context.tr('saved_quotes'),
                count: store.savedQuotes.length,
                onTap: () => openQuotes(context, savedOnly: true),
              ),
              const Divider(indent: 56),
              _CountRow(
                icon: Icons.people_outline_rounded,
                label: context.tr('followed_authors'),
                count: store.followingCount,
                onTap: () =>
                    openAuthorList(context, context.tr('followed_authors'), followedOnly: true),
              ),
            ],
          ),
        ),
        SectionHeader(title: context.tr('settings'), showAction: false),
        _Card(
          child: Column(
            children: [
              const _LanguageSetting(),
              if (onSignOut != null) ...[
                const Divider(indent: 56),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  leading: const Icon(Icons.logout_rounded),
                  title: Text(context.tr('sign_out')),
                  onTap: () => _confirmSignOut(context),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Профайлын хэсгүүдийн нийтлэг карт
class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Material(
        color: colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.outline),
        ),
        child: child,
      ),
    );
  }
}

/// Хэрэглэгчийн өөрөө сонгож профайлдаа тавьсан зохиолууд
class _FavoriteWorks extends StatelessWidget {
  const _FavoriteWorks();

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoryStore>();
    final works = store.profileWorks;
    return _Card(
      child: works.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(18),
              child: Text(
                context.tr('favorite_works_empty'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13, height: 1.45),
              ),
            )
          : Column(
              children: [
                for (final (index, story) in works.indexed) ...[
                  if (index > 0) const Divider(indent: 16),
                  InkWell(
                    onTap: () => openStory(context, story),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
                      child: Row(
                        children: [
                          BookCover(
                            storyId: story.id,
                            cover: story.coverImageUrl,
                            title: story.title,
                            genre: story.genre,
                            width: 52,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  story.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Lora',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                MetaText(story.authorName),
                                if (store.ratingOf(story.id) > 0) ...[
                                  const SizedBox(height: 4),
                                  RatingStars(rating: store.ratingOf(story.id)),
                                ],
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: context.tr('remove_from_profile'),
                            onPressed: () => store.toggleProfileWork(story.id),
                            icon: const Icon(Icons.close_rounded, size: 20),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final muted = colors.onSurface.withValues(alpha: 0.68);
    final store = context.watch<StoryStore>();
    return _Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ProfileAvatar(name: store.userName, photo: store.photo, radius: 40),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        store.userName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Lora',
                          fontSize: 24,
                          height: 1.2,
                          fontWeight: FontWeight.w600,
                          color: colors.onSurface,
                        ),
                      ),
                      if (store.username.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        MetaText('@${store.username}'),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              store.bio.isEmpty ? context.tr('bio_empty') : store.bio,
              style: TextStyle(
                fontSize: 15,
                height: 1.5,
                color: store.bio.isEmpty ? muted : colors.onSurface,
              ),
            ),
            if (store.favoriteBook.isNotEmpty) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(Icons.menu_book_rounded, size: 22, color: muted),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MetaText(context.tr('favorite_book')),
                        Text(
                          store.favoriteBook,
                          style: TextStyle(
                            fontFamily: 'Lora',
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: colors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 18),
            OutlinedButton(
              onPressed: () => openEditProfile(context),
              child: Text(context.tr('edit_profile')),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatPair extends StatelessWidget {
  const _StatPair({required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      children: [
        for (final (i, stat) in [left, right].indexed) ...[
          if (i > 0) const VerticalDivider(width: 1),
          Expanded(
            child: Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: stat),
          ),
        ],
      ],
    ),
  );
}

class _CountRow extends StatelessWidget {
  const _CountRow({
    required this.icon,
    required this.label,
    required this.count,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    leading: Icon(icon),
    title: Text(label),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$count', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(width: 6),
        const Icon(Icons.chevron_right_rounded),
      ],
    ),
    onTap: onTap,
  );
}

/// Профайл дээрх хэл солих мөр
class _LanguageSetting extends StatelessWidget {
  const _LanguageSetting();

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
      leading: const Icon(Icons.language_rounded),
      title: Text(context.tr('language')),
      trailing: SegmentedButton<AppLanguage>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: AppLanguage.mn, label: Text('Монгол')),
          ButtonSegment(value: AppLanguage.en, label: Text('English')),
        ],
        selected: {locale.language},
        onSelectionChanged: (value) => locale.setLanguage(value.first),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
      leading: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(color: colors.secondary, borderRadius: BorderRadius.circular(14)),
        child: Icon(icon, color: colors.onSurface),
      ),
      title: Text(
        title,
        style: const TextStyle(fontFamily: 'Lora', fontSize: 16, fontWeight: FontWeight.w600),
      ),
      subtitle: MetaText(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}

/// Шугамтай дэвтрийн хуудас шиг "шинэ түүх" карт
class _BlankPageCard extends StatelessWidget {
  const _BlankPageCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.lightSurface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: CustomPaint(
          painter: _NotebookPainter(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(60, 26, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('start_new_story'),
                  style: const TextStyle(
                    fontFamily: 'Lora',
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.lightText,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr('blank_canvas'),
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: AppTheme.lightTextSecondary,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.lightPrimary,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  label: Text(context.tr('start_writing')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NotebookPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rule = Paint()..color = const Color(0xFFDFE7F5);
    for (var y = 28.0; y < size.height; y += 28) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), rule);
    }
    canvas.drawLine(
      const Offset(42, 0),
      Offset(42, size.height),
      Paint()
        ..color = const Color(0xFFD98E9E)
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_NotebookPainter oldDelegate) => false;
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        value,
        style: TextStyle(
          fontFamily: 'Lora',
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      const SizedBox(height: 2),
      MetaText(label),
    ],
  );
}
