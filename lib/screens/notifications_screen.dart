import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../state/story_store.dart';
import '../widgets/book_cover.dart';
import '../widgets/common_widgets.dart';
import 'public_profile_screen.dart';
import 'story_reader_screen.dart';

/// Толгойн хонх. Уншаагүй мэдэгдэл байвал цэг гарна.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context) {
    final unread = context.select<StoryStore, int>((store) => store.unreadNotices);
    return IconButton(
      tooltip: context.tr('notifications'),
      onPressed: () =>
          Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => const NotificationsScreen())),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text('$unread'),
        child: Icon(Icons.notifications_outlined, color: Theme.of(context).colorScheme.onSurface),
      ),
    );
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final StoryStore _store = context.read<StoryStore>();

  /// Нээх үед уншаагүй байсан нь дэлгэц хаагдтал тодоороо үлдэнэ.
  final Set<String> _fresh = {};
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    var failed = false;
    try {
      await _store.loadNotices();
      _fresh.addAll([
        for (final notice in _store.notices)
          if (notice.unread) notice.key,
      ]);
      await _store.markNoticesRead();
    } catch (error) {
      debugPrint('Мэдэгдэл татаж чадсангүй: $error');
      failed = true;
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _failed = failed;
    });
  }

  void _open(AppNotice notice) {
    if (notice.kind == 'follow') {
      openPublicProfile(context, notice.actorId!);
    } else {
      unawaited(openStoryById(context, notice.storyId!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final notices = context.watch<StoryStore>().notices;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('notifications'))),
      body: notices.isEmpty
          ? _loading
                ? const Center(child: CircularProgressIndicator())
                : _failed
                ? LoadFailed(onRetry: _load)
                : ListView(
                    children: [
                      const SizedBox(height: 60),
                      EmptyStateWidget(
                        icon: Icons.notifications_none_rounded,
                        title: context.tr('no_notifications'),
                        subtitle: context.tr('no_notifications_hint'),
                      ),
                    ],
                  )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  for (final notice in notices)
                    _NoticeRow(
                      notice: notice,
                      fresh: _fresh.contains(notice.key),
                      onTap: () => _open(notice),
                    ),
                ],
              ),
            ),
    );
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow({required this.notice, required this.fresh, required this.onTap});

  final AppNotice notice;
  final bool fresh;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final name = notice.actorName;
    return InkWell(
      onTap: onTap,
      child: Container(
        color: fresh ? colors.primary.withValues(alpha: 0.08) : null,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (name != null)
              ProfileAvatar(name: name, photo: null, url: notice.actorPhotoUrl, radius: 21)
            else
              CircleAvatar(
                radius: 21,
                backgroundColor: colors.primary.withValues(alpha: 0.14),
                child: Icon(
                  notice.kind == 'like' ? Icons.favorite_rounded : Icons.star_rounded,
                  size: 20,
                  color: colors.primary,
                ),
              ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.notice(notice),
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.4,
                      fontWeight: fresh ? FontWeight.w600 : FontWeight.w400,
                      color: colors.onSurface,
                    ),
                  ),
                  if (notice.comment case final comment?) ...[
                    const SizedBox(height: 3),
                    MetaText('“$comment”'),
                  ],
                  const SizedBox(height: 3),
                  MetaText(context.l10n.ago(notice.at)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
