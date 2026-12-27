import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../screens/public_profile_screen.dart';
import '../state/story_store.dart';
import '../theme/app_theme.dart';
import 'book_cover.dart';
import 'common_widgets.dart';

/// Од харуулах мөр (унших зориулалттай)
class RatingStars extends StatelessWidget {
  const RatingStars({super.key, required this.rating, this.size = 16});

  final int rating;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$rating/5',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var star = 1; star <= 5; star++)
          Icon(
            star <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
            size: size,
            color: AppTheme.star,
          ),
      ],
    ),
  );
}

/// Түүхийн төгсгөл дэх үнэлгээ, like, профайлд нэмэх, сэтгэгдэл
class StoryFeedback extends StatefulWidget {
  const StoryFeedback({super.key, required this.storyId});

  final String storyId;

  @override
  State<StoryFeedback> createState() => _StoryFeedbackState();
}

class _StoryFeedbackState extends State<StoryFeedback> {
  final _comment = TextEditingController();
  bool _sending = false;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await context.read<StoryStore>().loadComments(widget.storyId);
      if (mounted && _loadFailed) setState(() => _loadFailed = false);
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _attempt(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      if (mounted) showMessage(context, context.tr('feedback_failed'));
    }
  }

  Future<void> _send() async {
    final text = _comment.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    await _attempt(() async {
      await context.read<StoryStore>().addComment(widget.storyId, text);
      _comment.clear();
      if (mounted) FocusScope.of(context).unfocus();
    });
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _togglePin(StoryStore store) => _attempt(() async {
    final adding = !store.isOnProfile(widget.storyId);
    final done = await store.toggleProfileWork(widget.storyId);
    if (mounted && done)
      showMessage(context, context.tr(adding ? 'profile_added' : 'profile_removed'));
  });

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoryStore>();
    final colors = Theme.of(context).colorScheme;
    final id = widget.storyId;
    final rating = store.ratingOf(id);
    final liked = store.isFavorite(id);
    final pinned = store.isOnProfile(id);
    final comments = store.commentsOf(id);
    final stats = store.statsOf(id);
    const heading = TextStyle(fontFamily: 'Lora', fontSize: 18, fontWeight: FontWeight.w600);

    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.tr('rate_title'), textAlign: TextAlign.center, style: heading),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var star = 1; star <= 5; star++)
                  IconButton(
                    tooltip: '$star/5',
                    // Сонгосон одоо дахин дарвал үнэлгээ арилна.
                    onPressed: () => _attempt(() => store.setRating(id, star == rating ? 0 : star)),
                    icon: Icon(
                      star <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: 34,
                      color: AppTheme.star,
                    ),
                  ),
              ],
            ),
            Center(
              child: MetaText(
                rating == 0 ? context.tr('rate_hint') : '${context.tr('your_rating')}: $rating/5',
              ),
            ),
            if (stats != null && stats.likes + stats.ratings > 0) ...[
              const SizedBox(height: 4),
              Center(
                child: MetaText(
                  [
                    if (stats.ratings > 0) '★ ${stats.average} (${stats.ratings})',
                    if (stats.likes > 0) '♥ ${stats.likes}',
                  ].join('  ·  '),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _choice(
                    context,
                    selected: liked,
                    icon: liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    label: 'like',
                    onTap: () => _attempt(() => store.toggleFavorite(id)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _choice(
                    context,
                    selected: pinned,
                    icon: pinned ? Icons.check_rounded : Icons.person_add_alt_rounded,
                    label: pinned ? 'on_profile' : 'add_to_profile',
                    onTap: () => _togglePin(store),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Text(
              comments.isEmpty
                  ? context.tr('comments')
                  : '${context.tr('comments')} · ${comments.length}',
              style: heading,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _comment,
              minLines: 1,
              maxLines: 5,
              maxLength: 1000,
              decoration: InputDecoration(
                hintText: context.tr('comment_hint'),
                counterText: '',
                suffixIcon: IconButton(
                  tooltip: context.tr('comment_send'),
                  onPressed: _sending ? null : _send,
                  icon: Icon(Icons.send_rounded, color: colors.primary),
                ),
              ),
            ),
            for (final comment in comments) _CommentRow(storyId: id, comment: comment),
            if (_loadFailed) LoadFailed(onRetry: _load),
            const SizedBox(height: 12),
            Text(
              context.tr(store.cloud == null ? 'comments_local' : 'comments_public'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }

  Widget _choice(
    BuildContext context, {
    required bool selected,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        backgroundColor: selected ? colors.primary : null,
        foregroundColor: selected ? colors.onPrimary : colors.primary,
      ),
      icon: Icon(icon, size: 20),
      label: Text(context.tr(label), maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}

class _CommentRow extends StatelessWidget {
  const _CommentRow({required this.storyId, required this.comment});

  final String storyId;
  final StoryComment comment;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoryStore>();
    final colors = Theme.of(context).colorScheme;
    String two(int value) => value.toString().padLeft(2, '0');
    final at = comment.createdAt;
    final mine = comment.authorId == store.userId;
    final name = mine ? store.userName : comment.authorName ?? '';
    void openAuthor() {
      if (comment.authorId case final id?) openPublicProfile(context, id);
    }

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: openAuthor,
            child: ProfileAvatar(
              name: name,
              photo: mine ? store.photo : null,
              url: comment.photoUrl,
              radius: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: openAuthor,
                  child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                MetaText('${at.year}.${two(at.month)}.${two(at.day)}'),
                const SizedBox(height: 4),
                Text(
                  comment.text,
                  style: TextStyle(fontSize: 15, height: 1.45, color: colors.onSurface),
                ),
              ],
            ),
          ),
          if (store.canDeleteComment(storyId, comment))
            IconButton(
              tooltip: context.tr('delete'),
              onPressed: () => store.deleteComment(storyId, comment.id),
              icon: const Icon(Icons.close_rounded, size: 18),
            ),
        ],
      ),
    );
  }
}
