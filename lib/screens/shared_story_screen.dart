import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/classic_stories.dart';
import '../state/story_store.dart';
import '../widgets/common_widgets.dart';
import '../widgets/story_rich_text.dart';

/// Холбоосоор орж ирсэн, бүртгэлгүй хүнд зохиолыг шууд уншуулна.
class SharedStoryScreen extends StatefulWidget {
  const SharedStoryScreen({super.key, required this.storyId, required this.onJoin});

  final String storyId;
  final VoidCallback onJoin;

  @override
  State<SharedStoryScreen> createState() => _SharedStoryScreenState();
}

class _SharedStoryScreenState extends State<SharedStoryScreen> {
  late var _story = _load();

  Future<SharedStory?> _load() async {
    if (classicStory(widget.storyId) case final classic?) {
      return SharedStory(
        title: classic.item.title,
        authorName: classic.item.authorName,
        genre: classic.item.genre,
        body: classic.body,
      );
    }
    return context.read<StoryStore>().cloud?.sharedStory(widget.storyId);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Dreamink'),
      actions: [
        TextButton(onPressed: widget.onJoin, child: Text(context.tr('sign_in'))),
        const SizedBox(width: 8),
      ],
    ),
    body: FutureBuilder(
      future: _story,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return LoadFailed(onRetry: () => setState(() => _story = _load()));
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final story = snapshot.data;
        if (story == null) {
          return ListView(
            children: [
              const SizedBox(height: 60),
              EmptyStateWidget(
                icon: Icons.auto_stories_rounded,
                title: context.tr('story_unavailable'),
                subtitle: context.tr('story_unavailable_hint'),
                actionLabel: context.tr('shared_join'),
                onActionTap: widget.onJoin,
              ),
            ],
          );
        }
        return _reader(context, story);
      },
    ),
  );

  Widget _reader(BuildContext context, SharedStory story) {
    final colors = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 48),
      children: [
        Text(
          story.title,
          style: TextStyle(
            fontFamily: 'Lora',
            fontSize: 30,
            height: 1.2,
            fontWeight: FontWeight.w600,
            color: colors.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        MetaText('${story.authorName} · ${context.l10n.genre(story.genre)}'),
        if (story.inBook) ...[
          const SizedBox(height: 20),
          PartTitle(part: story.part, chapter: story.chapter),
        ],
        const SizedBox(height: 28),
        StoryRichText(body: story.body, delta: story.delta, size: 18),
        const SizedBox(height: 40),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.tr('shared_title'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Lora',
                  fontSize: 18,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: widget.onJoin, child: Text(context.tr('shared_join'))),
            ],
          ),
        ),
      ],
    );
  }
}
