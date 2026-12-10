import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import '../models/discover_models.dart';
import '../widgets/common_widgets.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen>
    with TickerProviderStateMixin {
  late TextEditingController _searchController;
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  String _searchQuery = '';
  String _selectedGenre = 'All';
  final List<String> _genres = [
    'All',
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

  // Track interactive states
  final Set<String> _favoriteStories = {};
  final Set<String> _bookmarkedStories = {};
  final Set<String> _followedAuthors = {};
  final Set<String> _savedQuotes = {};

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOut),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
    );

    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() => _searchQuery = value);
  }

  void _onSearchClear() {
    _searchController.clear();
    setState(() => _searchQuery = '');
  }

  void _onFilterTap() {
    _showFilterBottomSheet();
  }

  void _onGenreSelected(String genre) {
    setState(() => _selectedGenre = genre);
  }

  void _toggleFavorite(String storyId) {
    setState(() {
      if (_favoriteStories.contains(storyId)) {
        _favoriteStories.remove(storyId);
      } else {
        _favoriteStories.add(storyId);
      }
    });
  }

  void _toggleBookmark(String storyId) {
    setState(() {
      if (_bookmarkedStories.contains(storyId)) {
        _bookmarkedStories.remove(storyId);
      } else {
        _bookmarkedStories.add(storyId);
      }
    });
  }

  void _toggleFollow(String authorId) {
    setState(() {
      if (_followedAuthors.contains(authorId)) {
        _followedAuthors.remove(authorId);
      } else {
        _followedAuthors.add(authorId);
      }
    });
  }

  void _toggleQuoteSave(String quoteId) {
    setState(() {
      if (_savedQuotes.contains(quoteId)) {
        _savedQuotes.remove(quoteId);
      } else {
        _savedQuotes.add(quoteId);
      }
    });
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _FilterBottomSheet(
        selectedGenres: _selectedGenre == 'All' ? [] : [_selectedGenre],
        onApply: (genres) {
          setState(() {
            _selectedGenre = genres.isEmpty ? 'All' : genres.first;
          });
          Navigator.pop(context);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark ? AppTheme.darkBackground : AppTheme.lightBackground;
    final textColor = Theme.of(context).colorScheme.onSurface;
    final secondaryColor = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6);
    final primaryColor = Theme.of(context).colorScheme.primary;
    final surfaceColor = Theme.of(context).colorScheme.surface;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Header
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: _buildHeader(context),
              ),
            ),
          ),

          // Search Bar
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: DiscoverSearchBar(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    onClear: _onSearchClear,
                    onFilterTap: _onFilterTap,
                    hasQuery: _searchQuery.isNotEmpty,
                  ),
                ),
              ),
            ),
          ),

          // Featured Stories
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: _buildFeaturedSection(context),
              ),
            ),
          ),

          // Trending Now
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: _buildTrendingSection(context),
              ),
            ),
          ),

          // Popular Authors
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: _buildPopularAuthorsSection(context),
              ),
            ),
          ),

          // Recommended for You
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: _buildRecommendedSection(context),
              ),
            ),
          ),

          // Quote of the Day
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: _buildQuoteSection(context),
              ),
            ),
          ),

          // AI Tools Preview
          SliverToBoxAdapter(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: _buildAIToolsSection(context),
              ),
            ),
          ),

          // Bottom padding for nav bar
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final textColor = Theme.of(context).colorScheme.onSurface;
    final secondaryColor = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6);
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Logo + Notification
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              DreaminkLogo(width: 100, height: 80),
              _HeaderIconButton(
                icon: Icons.notifications_outlined,
                onTap: () {
                  // TODO: Navigate to notifications
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Greeting
          Text(
            _getGreeting(context),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: secondaryColor,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            context.tr('find_next_favorite'),
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: textColor,
              height: 1.2,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }

  String _getGreeting(BuildContext context) {
    final hour = DateTime.now().hour;
    if (hour < 12) return context.l10n.isMn ? 'Өглөөний мэнд, уншигч минь.' : 'Good morning, reader.';
    if (hour < 17) return context.l10n.isMn ? 'Өдрийн мэнд, уншигч минь.' : 'Good afternoon, reader.';
    return context.l10n.isMn ? 'Оройн мэнд, уншигч минь.' : 'Good evening, reader.';
  }

  Widget _buildFeaturedSection(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final stories = DiscoverSampleData.featuredStories;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: context.tr('featured_stories'),
          actionLabel: context.tr('see_all'),
          onActionTap: () {
            // TODO: Navigate to all featured
          },
        ),
        SizedBox(
          height: 300,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: stories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 16),
            itemBuilder: (context, index) {
              final story = stories[index];
              final isFav = _favoriteStories.contains(story.id);
              final isBookmarked = _bookmarkedStories.contains(story.id);

              return SizedBox(
                width: MediaQuery.of(context).size.width - 60,
                child: FeaturedStoryBanner(
                  story: story.copyWith(
                    isFavorite: isFav,
                    isBookmarked: isBookmarked,
                  ),
                  onTap: () {
                    // TODO: Navigate to story reader
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTrendingSection(BuildContext context) {
    final stories = DiscoverSampleData.trendingStories;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: context.tr('trending_now'),
          actionLabel: context.tr('see_all'),
          onActionTap: () {
            // TODO: Navigate to all trending
          },
        ),
        SizedBox(
          height: 320,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: stories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final story = stories[index];
              final isFav = _favoriteStories.contains(story.id);
              final isBookmarked = _bookmarkedStories.contains(story.id);

              return TrendingStoryCard(
                story: story.copyWith(
                  isFavorite: isFav,
                  isBookmarked: isBookmarked,
                ),
                onTap: () {
                  // TODO: Navigate to story reader
                },
                onFavoriteTap: () => _toggleFavorite(story.id),
                onBookmarkTap: () => _toggleBookmark(story.id),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPopularAuthorsSection(BuildContext context) {
    final authors = DiscoverSampleData.popularAuthors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: context.tr('popular_authors'),
          actionLabel: context.tr('see_all'),
          onActionTap: () {
            // TODO: Navigate to all authors
          },
        ),
        SizedBox(
          height: 280,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: authors.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final author = authors[index];
              final isFollowing = _followedAuthors.contains(author.id);

              return AuthorCard(
                author: author.copyWith(isFollowing: isFollowing),
                onTap: () {
                  // TODO: Navigate to author profile
                },
                onFollowTap: () => _toggleFollow(author.id),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRecommendedSection(BuildContext context) {
    final stories = DiscoverSampleData.recommendedStories;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: context.tr('recommended_for_you'),
          actionLabel: context.tr('see_all'),
          onActionTap: () {
            // TODO: Navigate to all recommendations
          },
        ),
        SizedBox(
          height: 280,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: stories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final story = stories[index];
              final isFav = _favoriteStories.contains(story.id);
              final isBookmarked = _bookmarkedStories.contains(story.id);

              return RecommendedStoryCard(
                story: story.copyWith(
                  isFavorite: isFav,
                  isBookmarked: isBookmarked,
                ),
                onTap: () {
                  // TODO: Navigate to story reader
                },
                onFavoriteTap: () => _toggleFavorite(story.id),
                onBookmarkTap: () => _toggleBookmark(story.id),
                onRateTap: () {
                  // TODO: Show rating dialog
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildQuoteSection(BuildContext context) {
    final quote = DiscoverSampleData.quoteOfTheDay;
    final isSaved = _savedQuotes.contains(quote.id);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
      child: QuoteOfTheDayCard(
        quote: quote.copyWith(isSaved: isSaved),
        onCopy: () {
          // TODO: Copy to clipboard
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.tr('quote_copied'))),
          );
        },
        onSave: () => _toggleQuoteSave(quote.id),
      ),
    );
  }

  Widget _buildAIToolsSection(BuildContext context) {
    final tools = DiscoverSampleData.aiTools;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: context.tr('ai_tools_preview'),
          actionLabel: context.tr('explore'),
          onActionTap: () {
            // TODO: Navigate to AI tools
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.1,
            ),
            itemCount: tools.length,
            itemBuilder: (context, index) {
              final tool = tools[index];
              return AIToolPreviewCard(
                tool: tool,
                onTap: () {
                  // TODO: Navigate to AI tool
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${tool.title} ${context.tr('coming_soon')}')),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Filter bottom sheet
class _FilterBottomSheet extends StatefulWidget {
  const _FilterBottomSheet({
    required this.selectedGenres,
    required this.onApply,
  });

  final List<String> selectedGenres;
  final ValueChanged<List<String>> onApply;

  @override
  State<_FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<_FilterBottomSheet> {
  late List<String> _selectedGenres;
  final List<String> _allGenres = [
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
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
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
                    fontFamily: 'Georgia',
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
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: secondaryColor,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _allGenres.map((genre) {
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
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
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

/// Header icon button
class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final surfaceColor = Theme.of(context).colorScheme.surface;
    final borderColor = Theme.of(context).colorScheme.outline;
    final onSurfaceColor = Theme.of(context).colorScheme.onSurface;

    return Material(
      color: surfaceColor,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: borderColor),
          ),
          child: Icon(icon, color: onSurfaceColor, size: 22),
        ),
      ),
    );
  }
}