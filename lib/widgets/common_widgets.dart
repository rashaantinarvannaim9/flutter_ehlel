import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import '../theme/theme_provider.dart';
import '../models/discover_models.dart';
import 'book_cover.dart';

Color _muted(BuildContext context) =>
    Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.68);

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Үндсэн хуудас бүрийн дээд мөр: лого, нэр, нэг товч.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, this.icon, this.tooltip, this.onTap, this.eyebrow, this.title});

  final IconData? icon;
  final String? tooltip;
  final VoidCallback? onTap;
  final String? eyebrow;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const DreaminkLogo(width: 40, height: 40),
              const SizedBox(width: 10),
              Text(
                'Dreamink',
                style: TextStyle(
                  fontFamily: 'Lora',
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: colors.onSurface,
                ),
              ),
              const Spacer(),
              const ThemeToggleButton(),
              if (icon != null)
                IconButton(
                  onPressed: onTap,
                  tooltip: tooltip,
                  icon: Icon(icon, color: colors.onSurface),
                ),
            ],
          ),
          if (title != null) ...[
            const SizedBox(height: 24),
            if (eyebrow != null) ...[
              Text(eyebrow!, style: TextStyle(fontSize: 15, color: _muted(context))),
              const SizedBox(height: 6),
            ],
            Text(
              title!,
              style: TextStyle(
                fontFamily: 'Lora',
                fontSize: 32,
                fontWeight: FontWeight.w600,
                height: 1.2,
                letterSpacing: -0.4,
                color: colors.onSurface,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Цайвар, бараан горимыг нэг дарж солино.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      onPressed: () => context.read<ThemeProvider>().setThemeMode(
        isDark ? AppThemeMode.light : AppThemeMode.dark,
      ),
      tooltip: context.tr(isDark ? 'to_light_mode' : 'to_dark_mode'),
      icon: Icon(
        isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}

/// Хажуу тийш гүйдэг эгнээ. Өндөр нь агуулгаараа тодорхойлогддог тул карт тасрахгүй.
class HorizontalRail extends StatelessWidget {
  const HorizontalRail({super.key, required this.children, this.gap = 16});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: gap, children: children),
    );
  }
}

/// Хавтас, гарчиг, нэмэлт мөртэй энгийн номын карт.
class BookTile extends StatelessWidget {
  const BookTile({
    super.key,
    required this.story,
    this.width,
    this.meta,
    this.progress,
    this.showAuthor = true,
    this.overlay,
    this.onTap,
  });

  final StoryItem story;
  final double? width;
  final Widget? meta;
  final double? progress;
  final bool showAuthor;
  final Widget? overlay;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                BookCover(
                  title: story.title,
                  genre: story.genre,
                  author: showAuthor ? story.authorName : null,
                  reserveCorner: overlay != null,
                ),
                if (overlay != null) Positioned(right: 6, bottom: 6, child: overlay!),
              ],
            ),
            const SizedBox(height: 12),
            if (progress != null) ...[
              LinearProgressIndicator(
                value: progress,
                minHeight: 4,
                borderRadius: BorderRadius.circular(2),
                color: colors.primary,
                backgroundColor: colors.outline,
              ),
              const SizedBox(height: 8),
            ],
            Text(
              story.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Lora',
                fontSize: 15,
                height: 1.3,
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
            if (meta != null) ...[const SizedBox(height: 4), meta!],
          ],
        ),
      ),
    );
  }
}

class MetaText extends StatelessWidget {
  const MetaText(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(fontSize: 13, color: color ?? _muted(context)),
  );
}

class RatingText extends StatelessWidget {
  const RatingText({super.key, required this.story});

  final StoryItem story;

  @override
  Widget build(BuildContext context) {
    final time = '${story.readTimeMinutes} ${context.tr('min_read')}';
    if (story.rating == 0) return MetaText(time);
    return Row(
      children: [
        const Icon(Icons.star_rounded, size: 16, color: AppTheme.star),
        const SizedBox(width: 3),
        Flexible(child: MetaText('${story.rating} · $time')),
      ],
    );
  }
}

/// Серверээс уншиж чадаагүй үед
class LoadFailed extends StatelessWidget {
  const LoadFailed({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(context.tr('load_failed'), textAlign: TextAlign.center),
          const SizedBox(height: 14),
          OutlinedButton(onPressed: onRetry, child: Text(context.tr('retry'))),
        ],
      ),
    ),
  );
}

/// DREAMINK logo widget
class DreaminkLogo extends StatelessWidget {
  const DreaminkLogo({super.key, this.width = 120, this.height = 100});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (!isDark) {
      return SvgPicture.asset('assets/dreamink-sketch-paper-v5.svg', width: width, height: height);
    }
    return Image.asset(
      'assets/dreamink_logo.png',
      width: width,
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
    );
  }
}

/// Section header with title and "See All" action
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onActionTap,
    this.showAction = true,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onActionTap;
  final bool showAction;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontFamily: 'Lora',
                fontSize: 21,
                height: 1.25,
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
          ),
          if (showAction && actionLabel != null && onActionTap != null)
            TextButton(
              onPressed: onActionTap,
              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}

/// Search bar widget for Discover screen
class DiscoverSearchBar extends StatelessWidget {
  const DiscoverSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onClear,
    required this.onFilterTap,
    this.hasQuery = false,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final VoidCallback onFilterTap;
  final bool hasQuery;

  @override
  Widget build(BuildContext context) {
    final surfaceColor = Theme.of(context).colorScheme.surface;
    final borderColor = Theme.of(context).colorScheme.outline;
    final textColor = Theme.of(context).colorScheme.onSurface;
    final secondaryColor = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5);

    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: TextStyle(color: textColor, fontSize: 16),
        decoration: InputDecoration(
          hintText: context.tr('search_hint'),
          hintStyle: TextStyle(color: secondaryColor, fontSize: 16),
          prefixIcon: Icon(Icons.search_rounded, color: secondaryColor, size: 24),
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasQuery)
                IconButton(
                  icon: Icon(Icons.close_rounded, color: secondaryColor, size: 22),
                  onPressed: onClear,
                ),
              IconButton(
                icon: Icon(Icons.tune_rounded, color: secondaryColor, size: 24),
                onPressed: onFilterTap,
                tooltip: context.tr('filters_tooltip'),
              ),
            ],
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }
}

/// Featured story banner
class FeaturedStoryBanner extends StatelessWidget {
  const FeaturedStoryBanner({super.key, required this.story, required this.onTap});

  final StoryItem story;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = CoverPalette.of(story.genre, story.title);
    final background = Color.lerp(palette.base, Colors.black, 0.28)!;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: [
            BookCover(title: story.title, genre: story.genre, author: story.authorName, width: 128),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.genre(story.genre),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: palette.accent,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    story.description,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, height: 1.45, color: Color(0xFFF1F5FE)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '★ ${story.rating}  ·  ${story.readTimeMinutes} ${context.tr('min_read')}',
                    style: const TextStyle(fontSize: 13, color: Color(0xD9F1F5FE)),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: onTap,
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.accent,
                      foregroundColor: background,
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    child: Text(context.tr('read_now')),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Trending story card
class TrendingStoryCard extends StatelessWidget {
  const TrendingStoryCard({
    super.key,
    required this.story,
    required this.onTap,
    required this.onFavoriteTap,
  });

  final StoryItem story;
  final VoidCallback onTap;
  final VoidCallback onFavoriteTap;

  @override
  Widget build(BuildContext context) => BookTile(
    story: story,
    width: 156,
    onTap: onTap,
    meta: RatingText(story: story),
    overlay: CoverButton(
      icon: story.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      tooltip: context.tr('favorite'),
      onTap: onFavoriteTap,
    ),
  );
}

/// Recommended story card
class RecommendedStoryCard extends StatelessWidget {
  const RecommendedStoryCard({
    super.key,
    required this.story,
    required this.onTap,
    required this.onBookmarkTap,
  });

  final StoryItem story;
  final VoidCallback onTap;
  final VoidCallback onBookmarkTap;

  @override
  Widget build(BuildContext context) => BookTile(
    story: story,
    width: 128,
    onTap: onTap,
    meta: MetaText(context.l10n.genre(story.genre)),
    overlay: CoverButton(
      icon: story.isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
      tooltip: context.tr('save'),
      onTap: onBookmarkTap,
    ),
  );
}

/// Хавтас дээрх жижиг дугуй товч
class CoverButton extends StatelessWidget {
  const CoverButton({super.key, required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onTap,
    tooltip: tooltip,
    iconSize: 20,
    style: IconButton.styleFrom(
      backgroundColor: Colors.black.withValues(alpha: 0.45),
      foregroundColor: Colors.white,
      minimumSize: const Size(36, 36),
      padding: EdgeInsets.zero,
    ),
    icon: Icon(icon),
  );
}

/// Author card for Popular Authors section
class AuthorCard extends StatelessWidget {
  const AuthorCard({super.key, required this.author, this.onFollowTap});

  final AuthorItem author;
  final VoidCallback? onFollowTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: 124,
      child: Column(
        children: [
          InitialAvatar(name: author.name, radius: 40),
          const SizedBox(height: 12),
          Text(
            author.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Lora',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          MetaText(
            '${_formatCount(author.followersCount)} ${context.tr('followers').toLowerCase()}',
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: onFollowTap,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              backgroundColor: author.isFollowing ? colors.secondary : null,
            ),
            child: Text(author.isFollowing ? context.tr('following') : context.tr('follow')),
          ),
        ],
      ),
    );
  }

  String _formatCount(int count) {
    if (count >= 1000000) return '${(count / 1000000).toStringAsFixed(1)}M';
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}K';
    return count.toString();
  }
}

/// Quote of the Day card
class QuoteOfTheDayCard extends StatelessWidget {
  const QuoteOfTheDayCard({
    super.key,
    required this.quote,
    required this.onCopy,
    required this.onSave,
  });

  final QuoteItem quote;
  final VoidCallback onCopy;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
      decoration: BoxDecoration(color: colors.secondary, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MetaText(context.tr('quote_of_the_day')),
          const SizedBox(height: 12),
          Text(
            '“${quote.text}”',
            style: TextStyle(
              fontFamily: 'Lora',
              fontSize: 20,
              height: 1.5,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            quote.author,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.onSurface),
          ),
          const SizedBox(height: 8),
          Transform.translate(
            offset: const Offset(-12, 0),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: onCopy,
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: Text(context.tr('copy')),
                ),
                TextButton.icon(
                  onPressed: onSave,
                  icon: Icon(
                    quote.isSaved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
                    size: 18,
                  ),
                  label: Text(quote.isSaved ? context.tr('saved') : context.tr('save')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// AI хэрэгслийн мөр
class AIToolRow extends StatelessWidget {
  const AIToolRow({super.key, required this.tool, required this.onTap});

  final AIToolItem tool;
  final VoidCallback onTap;

  static const _icons = {
    'lightbulb': Icons.lightbulb_outline_rounded,
    'auto_fix_high': Icons.auto_fix_high_rounded,
    'timeline': Icons.timeline_rounded,
    'arrow_forward': Icons.history_edu_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(color: tool.color, borderRadius: BorderRadius.circular(14)),
        child: Icon(_icons[tool.iconName], color: AppTheme.lightText, size: 24),
      ),
      title: Text(
        tool.title,
        style: TextStyle(
          fontFamily: 'Lora',
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: colors.onSurface,
        ),
      ),
      subtitle: Text(
        tool.description,
        style: TextStyle(fontSize: 13, height: 1.4, color: _muted(context)),
      ),
      trailing: Icon(Icons.chevron_right_rounded, color: _muted(context)),
    );
  }
}

/// Bottom navigation bar for the app
class DreaminkBottomNavBar extends StatelessWidget {
  const DreaminkBottomNavBar({super.key, required this.currentIndex, required this.onTap});

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    NavigationDestination item(IconData icon, IconData selected, String key) =>
        NavigationDestination(
          icon: Icon(icon),
          selectedIcon: Icon(selected),
          label: context.tr(key),
        );

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Theme.of(context).colorScheme.outline)),
      ),
      child: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: onTap,
        destinations: [
          item(Icons.home_outlined, Icons.home_rounded, 'home'),
          item(Icons.explore_outlined, Icons.explore_rounded, 'discover'),
          item(Icons.edit_outlined, Icons.edit_rounded, 'write'),
          item(Icons.library_books_outlined, Icons.library_books_rounded, 'library'),
          item(Icons.person_outline_rounded, Icons.person_rounded, 'profile'),
        ],
      ),
    );
  }
}

/// Empty state widget
class EmptyStateWidget extends StatelessWidget {
  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onActionTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    final secondaryColor = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5);
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 48, color: primaryColor),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Georgia',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: secondaryColor, height: 1.5),
            ),
            if (actionLabel != null && onActionTap != null) ...[
              const SizedBox(height: 24),
              FilledButton(onPressed: onActionTap, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Loading shimmer placeholder
class ShimmerPlaceholder extends StatefulWidget {
  const ShimmerPlaceholder({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 12,
  });

  final double width;
  final double height;
  final double borderRadius;

  @override
  State<ShimmerPlaceholder> createState() => _ShimmerPlaceholderState();
}

class _ShimmerPlaceholderState extends State<ShimmerPlaceholder>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: const Duration(milliseconds: 1500), vsync: this)
      ..repeat(reverse: true);
    _animation = Tween<double>(
      begin: 0.4,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark
        ? Colors.white.withValues(alpha: 0.1)
        : Colors.black.withValues(alpha: 0.06);
    final highlightColor = isDark
        ? Colors.white.withValues(alpha: 0.2)
        : Colors.black.withValues(alpha: 0.12);

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: Color.lerp(baseColor, highlightColor, _animation.value),
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}
