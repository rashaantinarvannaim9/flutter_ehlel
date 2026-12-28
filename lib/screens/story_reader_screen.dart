import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/classic_stories.dart';
import '../models/discover_models.dart';
import '../state/story_store.dart';
import '../widgets/common_widgets.dart';
import '../widgets/story_feedback.dart';
import '../widgets/story_rich_text.dart';
import 'public_profile_screen.dart';
import 'story_list_screen.dart';

void openStory(BuildContext context, StoryItem story) {
  Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => StoryReaderScreen(story: story)));
}

class StoryReaderScreen extends StatefulWidget {
  const StoryReaderScreen({super.key, required this.story});

  final StoryItem story;

  @override
  State<StoryReaderScreen> createState() => _StoryReaderScreenState();
}

class _StoryReaderScreenState extends State<StoryReaderScreen> {
  final _scroll = ScrollController();
  late final StoryStore _store = context.read<StoryStore>();
  late final ClassicStory? _classic = classicStory(widget.story.id);

  /// Бусдын зохиолыг серверээс татаж дуустал хоосон
  List<({String title, String body})> _chapters = const [];
  String? _delta;
  bool _loadFailed = false;
  int _chapter = 0;

  // Зөвхөн нээгээд гарахыг биш, үнэхээр уншсаныг streak-д тооцно.
  Timer? _readingTimer;
  int _readSeconds = 0;
  int _neededSeconds = 0;
  bool _mustScroll = false;
  double _startOffset = 0;
  double _scrolled = 0;
  DateTime _lastTouch = DateTime.now();

  @override
  void initState() {
    super.initState();
    final own = _store.userStory(widget.story.id);
    if (_classic case final classic?) {
      _show([(title: '', body: classic.body)]);
    } else if (own != null) {
      _delta = own.delta;
      _show([(title: '', body: own.body)]);
    } else {
      _download();
    }
  }

  Future<void> _download() async {
    try {
      final text = await _store.cloud!.storyText(widget.story.id);
      if (!mounted) return;
      setState(() {
        _loadFailed = false;
        _delta = text.delta;
        _show([(title: '', body: text.body)]);
      });
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  void _show(List<({String title, String body})> chapters) {
    _chapters = chapters;
    final saved = _store.positionOf(widget.story.id);
    final finished = saved != null && saved.progress >= 0.99;
    if (saved != null && !finished) {
      _chapter = saved.chapter.clamp(0, _chapters.length - 1);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (saved != null && !finished && _scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent * saved.offset);
      }
      _save();
      if (_store.userStory(widget.story.id) == null) _startReadingTimer();
    });
  }

  /// Унших хугацааны 40% (10 секундээс 2 минут) уншвал өнөөдөр уншсанд тооцно.
  /// Урт зохиолыг бас гүйлгэсэн байх ёстой.
  void _startReadingTimer() {
    if (_store.readOn(DateTime.now())) return;
    final words = _chapters.fold(0, (sum, chapter) => sum + countWords(chapter.body));
    _neededSeconds = (words / 180 * 60 * 0.4).round().clamp(10, 120);
    _mustScroll = words > 150;
    _startOffset = _scroll.hasClients ? _scroll.offset : 0;
    _readingTimer?.cancel();
    _readingTimer = Timer.periodic(const Duration(seconds: 1), (_) => _countSecond());
  }

  void _countSecond() {
    final state = WidgetsBinding.instance.lifecycleState;
    final visible = state == null || state == AppLifecycleState.resumed;
    // Хажуугаар нь орхичихсон бол тоолохгүй: дэлгэцэнд хүрснээс хойш 90 секунд
    final idle = DateTime.now().difference(_lastTouch).inSeconds > 90;
    if (!visible || idle || ModalRoute.of(context)?.isCurrent != true) return;
    if (_scroll.hasClients) {
      _scrolled = math.max(_scrolled, (_scroll.offset - _startOffset).abs());
    }
    _readSeconds++;
    if (_readSeconds < _neededSeconds || (_mustScroll && _scrolled < 200)) return;
    _readingTimer?.cancel();
    if (_store.markReadToday()) {
      showMessage(
        context,
        '${context.tr('streak_counted')} ${_store.streak} ${context.tr('streak_days')}',
      );
    }
  }

  @override
  void dispose() {
    _readingTimer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _save({bool finished = false}) {
    var offset = 0.0;
    if (finished) {
      offset = 1;
    } else if (_scroll.hasClients && _scroll.position.maxScrollExtent > 0) {
      offset = (_scroll.offset / _scroll.position.maxScrollExtent).clamp(0.0, 1.0);
    }
    _store.savePosition(widget.story.id, ReadingPosition(_chapter, offset, _chapters.length));
  }

  void _goTo(int chapter) {
    setState(() => _chapter = chapter);
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _save();
  }

  void _showTextSize() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final store = context.watch<StoryStore>();
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('text_size'), style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text('А', style: TextStyle(fontFamily: 'Lora', fontSize: 15)),
                    Expanded(
                      child: Slider(
                        min: 14,
                        max: 28,
                        divisions: 7,
                        value: store.fontSize.clamp(14, 28),
                        label: store.fontSize.round().toString(),
                        onChanged: store.setFontSize,
                      ),
                    ),
                    const Text('А', style: TextStyle(fontFamily: 'Lora', fontSize: 28)),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<StoryStore>();
    final colors = Theme.of(context).colorScheme;
    final story = widget.story;
    if (_chapters.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: _loadFailed
            ? LoadFailed(onRetry: _download)
            : const Center(child: CircularProgressIndicator()),
      );
    }
    final chapter = _chapters[_chapter];
    final isLast = _chapter == _chapters.length - 1;
    final favorite = store.isFavorite(story.id);
    final bookmarked = store.isBookmarked(story.id);

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: context.tr('text_size'),
            onPressed: _showTextSize,
            icon: const Icon(Icons.text_fields_rounded),
          ),
          IconButton(
            tooltip: context.tr('favorite'),
            onPressed: () => store.toggleFavorite(story.id),
            icon: Icon(favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded),
          ),
          IconButton(
            tooltip: context.tr('save'),
            onPressed: () => store.toggleBookmark(story.id),
            icon: Icon(bookmarked ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: NotificationListener<ScrollEndNotification>(
        onNotification: (_) {
          _lastTouch = DateTime.now();
          _save();
          return false;
        },
        child: ListView(
          controller: _scroll,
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
            GestureDetector(
              onTap: switch ((story.authorId, DiscoverSampleData.authorNamed(story.authorName))) {
                (final id?, _) => () => openPublicProfile(context, id),
                (_, final author?) => () => openAuthor(context, author),
                _ => null,
              },
              child: MetaText(
                [
                  story.authorName,
                  context.l10n.genre(story.genre),
                  if (_classic case final classic? when classic.year.isNotEmpty) classic.year,
                ].join(' · '),
              ),
            ),
            const SizedBox(height: 28),
            if (chapter.title.isNotEmpty) ...[
              Text(
                '${_chapter + 1}. ${chapter.title}',
                style: TextStyle(
                  fontFamily: 'Lora',
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (_classic != null)
              SelectableText(
                chapter.body,
                style: TextStyle(
                  fontFamily: 'Lora',
                  fontSize: store.fontSize,
                  height: 1.7,
                  color: colors.onSurface,
                ),
              )
            else
              StoryRichText(body: chapter.body, delta: _delta, size: store.fontSize),
            if (_classic case final classic?) ...[
              const SizedBox(height: 20),
              MetaText(context.tr('source_${classic.source.name}')),
            ],
            const SizedBox(height: 36),
            Row(
              children: [
                if (_chapter > 0)
                  OutlinedButton(
                    onPressed: () => _goTo(_chapter - 1),
                    child: Text(context.tr('previous')),
                  ),
                const Spacer(),
                FilledButton(
                  onPressed: () {
                    if (isLast) {
                      _save(finished: true);
                      Navigator.pop(context);
                    } else {
                      _goTo(_chapter + 1);
                    }
                  },
                  child: Text(context.tr(isLast ? 'finish' : 'next_chapter')),
                ),
              ],
            ),
            const SizedBox(height: 36),
            StoryFeedback(storyId: story.id),
          ],
        ),
      ),
    );
  }
}
