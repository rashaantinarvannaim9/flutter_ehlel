import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/discover_models.dart';
import '../services/cloud.dart';
import '../state/story_store.dart';
import '../widgets/book_cover.dart';
import '../widgets/common_widgets.dart';
import 'story_list_screen.dart';

/// Өөр хэрэглэгчийн профайлыг нээнэ. Сервергүй үед юу ч хийхгүй.
void openPublicProfile(BuildContext context, String userId) {
  if (context.read<StoryStore>().cloud == null) return;
  Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => PublicProfileScreen(userId: userId)));
}

class PublicProfileScreen extends StatefulWidget {
  const PublicProfileScreen({super.key, required this.userId});

  final String userId;

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  late final Cloud _cloud = context.read<StoryStore>().cloud!;
  late var _data = _cloud.publicProfile(widget.userId);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr('profile'))),
    body: FutureBuilder(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return LoadFailed(
            onRetry: () => setState(() => _data = _cloud.publicProfile(widget.userId)),
          );
        }
        final data = snapshot.data;
        if (data == null) return const Center(child: CircularProgressIndicator());
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
          children: [
            _header(context, data.profile, data.followers),
            ..._section(context, 'favorite_works', data.works),
            ..._section(context, 'published_stories', data.stories),
          ],
        );
      },
    ),
  );

  Widget _header(BuildContext context, CloudProfile profile, int followers) => Column(
    children: [
      ProfileAvatar(
        name: profile.nickname,
        photo: null,
        url: _cloud.photoUrl(profile.photoPath),
        radius: 48,
      ),
      const SizedBox(height: 14),
      Text(profile.nickname, style: Theme.of(context).textTheme.headlineSmall),
      if (profile.username.isNotEmpty) ...[
        const SizedBox(height: 2),
        MetaText('@${profile.username}'),
      ],
      if (profile.bio.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text(
          profile.bio,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, height: 1.5),
        ),
      ],
      if (profile.favoriteBook.isNotEmpty) ...[
        const SizedBox(height: 10),
        MetaText('${context.tr('favorite_book')}: ${profile.favoriteBook}'),
      ],
      if (_cloud.hasBooks) ...[
        const SizedBox(height: 10),
        MetaText('$followers ${context.tr('followers')}'),
        if (profile.id != _cloud.userId) ...[
          const SizedBox(height: 14),
          FollowButton(
            person: Person(
              id: profile.id,
              name: profile.nickname,
              photoUrl: _cloud.photoUrl(profile.photoPath),
            ),
            onDone: () => setState(() => _data = _cloud.publicProfile(widget.userId)),
          ),
        ],
      ],
    ],
  );

  List<Widget> _section(BuildContext context, String title, List<StoryItem> stories) => [
    const SizedBox(height: 32),
    Text(context.tr(title), style: Theme.of(context).textTheme.titleLarge),
    const SizedBox(height: 14),
    if (stories.isEmpty) MetaText(context.tr('nothing_here')) else StoryGrid(stories: stories),
  ];
}

/// Хэрэглэгчийг дагах, болих товч
class FollowButton extends StatelessWidget {
  const FollowButton({super.key, required this.person, this.onDone});

  final Person person;

  /// Серверт хадгалагдсаны дараа
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoryStore>();
    final on = store.isFollowingUser(person.id);
    Future<void> toggle() async {
      if (await store.toggleFollowUser(person) && context.mounted) onDone?.call();
    }

    final label = Text(context.tr(on ? 'following' : 'follow'));
    return on
        ? OutlinedButton(onPressed: toggle, child: label)
        : FilledButton(onPressed: toggle, child: label);
  }
}
