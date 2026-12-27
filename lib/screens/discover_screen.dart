import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/discover_models.dart';
import '../state/story_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'story_list_screen.dart';
import 'story_reader_screen.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _search = TextEditingController();
  List<String> _genres = [];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _isSearching => _search.text.trim().isNotEmpty || _genres.isNotEmpty;

  List<StoryItem> _results(StoryStore store) {
    final words = _search.text.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    return store.catalog.where((story) {
      if (_genres.isNotEmpty && !_genres.contains(story.genre)) return false;
      final text = [
        story.title,
        story.authorName,
        story.genre,
        context.l10n.genre(story.genre),
        story.description,
      ].join(' ').toLowerCase();
      return words.every(text.contains);
    }).toList();
  }

  void _showFilters() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _FilterBottomSheet(
        selectedGenres: _genres,
        onApply: (genres) {
          setState(() => _genres = [...genres]);
          Navigator.pop(sheetContext);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoryStore>();
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        ScreenHeader(
          icon: Icons.notifications_outlined,
          tooltip: context.tr('notifications'),
          onTap: () => showMessage(context, context.tr('no_notifications')),
          eyebrow: _greeting(context),
          title: context.tr('find_next_favorite'),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: DiscoverSearchBar(
            controller: _search,
            onChanged: (_) => setState(() {}),
            onClear: () => setState(_search.clear),
            onFilterTap: _showFilters,
            hasQuery: _search.text.isNotEmpty,
          ),
        ),
        if (_isSearching) ..._buildResults(context, store) else ..._buildSections(context, store),
      ],
    );
  }

  String _greeting(BuildContext context) {
    final hour = DateTime.now().hour;
    final isMn = context.l10n.isMn;
    if (hour < 12) return isMn ? 'Өглөөний мэнд, уншигч минь.' : 'Good morning, reader.';
    if (hour < 17) return isMn ? 'Өдрийн мэнд, уншигч минь.' : 'Good afternoon, reader.';
    return isMn ? 'Оройн мэнд, уншигч минь.' : 'Good evening, reader.';
  }

  List<Widget> _buildResults(BuildContext context, StoryStore store) {
    final results = _results(store);
    final query = _search.text.trim().toLowerCase();
    final authors = query.isEmpty || _genres.isNotEmpty
        ? const <AuthorItem>[]
        : DiscoverSampleData.popularAuthors
              .where((author) => author.name.toLowerCase().contains(query))
              .toList();
    return [
      if (_genres.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final genre in _genres)
                InputChip(
                  label: Text(context.l10n.genre(genre)),
                  onDeleted: () => setState(() => _genres = [..._genres]..remove(genre)),
                ),
            ],
          ),
        ),
      if (results.isEmpty && authors.isEmpty)
        EmptyStateWidget(
          icon: Icons.search_off_rounded,
          title: context.tr('no_results'),
          subtitle: context.tr('no_results_hint'),
          actionLabel: context.tr('clear_all'),
          onActionTap: () => setState(() {
            _search.clear();
            _genres = [];
          }),
        )
      else ...[
        SectionHeader(
          title: '${results.length + authors.length} ${context.tr('results')}',
          showAction: false,
        ),
        for (final author in authors) AuthorRow(author: author),
        for (final story in results)
          StoryRow(
            title: story.title,
            genre: story.genre,
            meta: '${story.authorName} · ${context.l10n.genre(story.genre)}',
            onTap: () => openStory(context, story),
          ),
      ],
    ];
  }

  List<Widget> _buildSections(BuildContext context, StoryStore store) {
    final featured = DiscoverSampleData.featuredStories;
    final trending = DiscoverSampleData.trendingStories;
    final recommended = DiscoverSampleData.recommendedStories;
    final quote = DiscoverSampleData.quoteOfTheDay;

    Widget header(String key, List<StoryItem> stories) => SectionHeader(
      title: context.tr(key),
      actionLabel: context.tr('see_all'),
      onActionTap: () => openStoryList(context, context.tr(key), stories),
    );

    final community = store.communityStories;
    return [
      if (community.isNotEmpty) ...[
        header('community_stories', community),
        HorizontalRail(
          children: [
            for (final story in community.take(20))
              BookTile(story: story, width: 118, onTap: () => openStory(context, story)),
          ],
        ),
      ],
      header('featured_stories', featured),
      HorizontalRail(
        children: [
          for (final story in featured)
            SizedBox(
              width: MediaQuery.sizeOf(context).width - 56,
              child: FeaturedStoryBanner(story: story, onTap: () => openStory(context, story)),
            ),
        ],
      ),
      header('trending_now', trending),
      HorizontalRail(
        children: [
          for (final story in trending)
            TrendingStoryCard(
              story: story.copyWith(isFavorite: store.isFavorite(story.id)),
              onTap: () => openStory(context, story),
              onFavoriteTap: () => store.toggleFavorite(story.id),
            ),
        ],
      ),
      SectionHeader(
        title: context.tr('popular_authors'),
        actionLabel: context.tr('see_all'),
        onActionTap: () => openAuthorList(context, context.tr('popular_authors')),
      ),
      HorizontalRail(
        children: [
          for (final author in DiscoverSampleData.popularAuthors)
            AuthorCard(
              author: author.copyWith(isFollowing: store.isFollowing(author.id)),
              onFollowTap: () => store.toggleFollow(author.id),
            ),
        ],
      ),
      header('recommended_for_you', recommended),
      HorizontalRail(
        children: [
          for (final story in recommended)
            RecommendedStoryCard(
              story: story.copyWith(isBookmarked: store.isBookmarked(story.id)),
              onTap: () => openStory(context, story),
              onBookmarkTap: () => store.toggleBookmark(story.id),
            ),
        ],
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
        child: QuoteOfTheDayCard(
          quote: quote.copyWith(isSaved: store.isQuoteSaved(quote.id)),
          onCopy: () async {
            await Clipboard.setData(ClipboardData(text: '“${quote.text}” — ${quote.author}'));
            if (context.mounted) showMessage(context, context.tr('quote_copied'));
          },
          onSave: () => store.toggleQuote(quote.id),
        ),
      ),
      SectionHeader(title: context.tr('ai_tools_preview'), showAction: false),
      for (final tool in DiscoverSampleData.aiTools)
        AIToolRow(
          tool: tool,
          onTap: () => showMessage(context, '${tool.title} ${context.tr('coming_soon')}'),
        ),
    ];
  }
}

/// Filter bottom sheet
class _FilterBottomSheet extends StatefulWidget {
  const _FilterBottomSheet({required this.selectedGenres, required this.onApply});

  final List<String> selectedGenres;
  final ValueChanged<List<String>> onApply;

  @override
  State<_FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<_FilterBottomSheet> {
  late List<String> _selectedGenres;

  @override
  void initState() {
    super.initState();
    _selectedGenres = List.from(widget.selectedGenres);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark ? AppTheme.darkSurface : AppTheme.lightSurface;
    final textColor = Theme.of(context).colorScheme.onSurface;
    final secondaryColor = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6);
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle bar
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 20),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: secondaryColor.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // Title
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  context.tr('filters'),
                  style: TextStyle(
                    fontFamily: 'Lora',
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() => _selectedGenres.clear());
                  },
                  child: Text(
                    context.tr('clear_all'),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: secondaryColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Genres
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              context.tr('genres'),
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: secondaryColor),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: storyGenres.map((genre) {
                final isSelected = _selectedGenres.contains(genre);
                return FilterChip(
                  label: Text(context.l10n.genre(genre)),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedGenres.add(genre);
                      } else {
                        _selectedGenres.remove(genre);
                      }
                    });
                  },
                  selectedColor: primaryColor.withValues(alpha: 0.2),
                  checkmarkColor: primaryColor,
                  side: BorderSide(
                    color: isSelected ? primaryColor : Theme.of(context).colorScheme.outline,
                  ),
                  labelStyle: TextStyle(
                    color: isSelected ? primaryColor : Theme.of(context).colorScheme.onSurface,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  ),
                  backgroundColor: backgroundColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 24),
          // Apply button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: () => widget.onApply(_selectedGenres),
                child: Text(
                  context.tr('apply_filters'),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
