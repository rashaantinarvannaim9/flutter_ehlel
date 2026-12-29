import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/discover_models.dart';
import '../state/story_store.dart';
import '../widgets/book_cover.dart';
import '../widgets/common_widgets.dart';
import 'public_profile_screen.dart';
import 'story_reader_screen.dart';

void openStoryList(BuildContext context, String title, List<StoryItem> stories) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
          children: [StoryGrid(stories: stories)],
        ),
      ),
    ),
  );
}

void openAuthorList(BuildContext context, String title, {bool followedOnly = false}) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: _AuthorList(followedOnly: followedOnly),
      ),
    ),
  );
}

void openAuthor(BuildContext context, AuthorItem author) {
  Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => _AuthorScreen(author: author)));
}

/// Зохиолчийн тухай ба апп дахь зохиолууд нь
class _AuthorScreen extends StatelessWidget {
  const _AuthorScreen({required this.author});

  final AuthorItem author;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoryStore>();
    final stories = author.stories;
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          Center(child: InitialAvatar(name: author.name, radius: 48)),
          const SizedBox(height: 16),
          Text(
            author.fullName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Lora',
              fontSize: 24,
              height: 1.3,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Center(child: MetaText(author.years)),
          const SizedBox(height: 12),
          Text(
            author.bio,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, height: 1.5),
          ),
          const SizedBox(height: 16),
          Center(
            child: OutlinedButton(
              onPressed: () => store.toggleFollow(author.id),
              child: Text(context.tr(store.isFollowing(author.id) ? 'following' : 'follow')),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            '${stories.length} ${context.tr('works')}',
            style: const TextStyle(fontFamily: 'Lora', fontSize: 20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          StoryGrid(stories: stories),
        ],
      ),
    );
  }
}

/// Гурван баганатай хавтаснуудын тор
class StoryGrid extends StatelessWidget {
  const StoryGrid({super.key, required this.stories});

  final List<StoryItem> stories;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Wrap(
      spacing: 16,
      runSpacing: 24,
      children: [
        for (final story in stories)
          BookTile(
            story: story,
            width: (box.maxWidth - 32) / 3 - 0.01,
            meta: MetaText(story.parts > 1 ? context.l10n.parts(story.parts) : story.authorName),
            onTap: () => openStory(context, story),
          ),
      ],
    ),
  );
}

/// Хайлтын үр дүн, ноорог зэрэгт хэрэглэх мөр
class StoryRow extends StatelessWidget {
  const StoryRow({
    super.key,
    this.storyId,
    this.cover = '',
    required this.title,
    required this.genre,
    required this.meta,
    required this.onTap,
  });

  final String? storyId;
  final String cover;
  final String title;
  final String genre;
  final String meta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            BookCover(storyId: storyId, cover: cover, title: title, genre: genre, width: 52),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Lora',
                      fontSize: 16,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  MetaText(meta),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}

class _AuthorList extends StatelessWidget {
  const _AuthorList({required this.followedOnly});

  final bool followedOnly;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoryStore>();
    final authors = DiscoverSampleData.popularAuthors
        .where((author) => !followedOnly || store.isFollowing(author.id))
        .toList();
    final people = followedOnly ? store.following : const <Person>[];
    if (authors.isEmpty && people.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Text(context.tr('no_followed'), style: const TextStyle(fontSize: 16)),
      );
    }
    return ListView(
      children: [
        for (final person in people)
          ListTile(
            onTap: () => openPublicProfile(context, person.id),
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            leading: ProfileAvatar(
              name: person.name,
              photo: null,
              url: person.photoUrl,
              radius: 26,
            ),
            title: Text(
              person.name,
              style: const TextStyle(fontFamily: 'Lora', fontSize: 16, fontWeight: FontWeight.w600),
            ),
            trailing: FollowButton(person: person),
          ),
        for (final author in authors) AuthorRow(author: author),
      ],
    );
  }
}

/// Зохиолчийн мөр, дагах товчтой
class AuthorRow extends StatelessWidget {
  const AuthorRow({super.key, required this.author});

  final AuthorItem author;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoryStore>();
    return ListTile(
      onTap: () => openAuthor(context, author),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: InitialAvatar(name: author.name, radius: 26),
      title: Text(
        author.name,
        style: const TextStyle(fontFamily: 'Lora', fontSize: 16, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(author.bio, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: OutlinedButton(
        onPressed: () => store.toggleFollow(author.id),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        ),
        child: Text(context.tr(store.isFollowing(author.id) ? 'following' : 'follow')),
      ),
    );
  }
}
