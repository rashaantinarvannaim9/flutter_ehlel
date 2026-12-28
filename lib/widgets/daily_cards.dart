import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/daily_quotes.dart';
import '../screens/story_reader_screen.dart';
import '../state/story_store.dart';
import 'common_widgets.dart';

/// Ишлэл, хэн хаана хэлсэн нь. Апп дахь зохиолынх бол дарахад зохиол нь нээгдэнэ.
class QuoteView extends StatelessWidget {
  const QuoteView({super.key, required this.quote});

  final QuoteItem quote;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final muted = colors.onSurface.withValues(alpha: 0.6);
    final story = quote.story;
    return InkWell(
      onTap: story == null ? null : () => openStory(context, story),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(36, 20, 36, 12),
        child: Column(
          children: [
            Text(
              quote.text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Lora',
                fontSize: 18,
                height: 1.6,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              quote.by,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, height: 1.4, color: muted),
            ),
            const SizedBox(height: 4),
            _QuoteButtons(quote: quote),
          ],
        ),
      ),
    );
  }
}

/// Судлах хуудасны эхэнд өдөр бүр солигдох ишлэл
class DailyQuote extends StatelessWidget {
  const DailyQuote({super.key, required this.greeting});

  final String greeting;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final quote = quoteOf(DateTime.now());
    final story = quote.story;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            greeting,
            style: TextStyle(fontSize: 15, color: colors.onSurface.withValues(alpha: 0.68)),
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: story == null ? null : () => openStory(context, story),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quote.text,
                  style: TextStyle(
                    fontFamily: 'Lora',
                    fontSize: quote.text.length > 60 ? 21 : 25,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(quote.by, style: TextStyle(fontSize: 14, height: 1.4, color: colors.primary)),
              ],
            ),
          ),
          Transform.translate(
            offset: const Offset(-12, 0),
            child: Row(
              children: [
                _QuoteButtons(quote: quote),
                const Spacer(),
                Transform.translate(
                  offset: const Offset(24, 0),
                  child: TextButton(
                    onPressed: () => openQuotes(context),
                    child: Text(context.tr('more_quotes')),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuoteButtons extends StatelessWidget {
  const _QuoteButtons({required this.quote});

  final QuoteItem quote;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final muted = colors.onSurface.withValues(alpha: 0.6);
    final store = context.watch<StoryStore>();
    final saved = store.isQuoteSaved(quote.id);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: () => store.toggleQuote(quote.id),
          tooltip: context.tr(saved ? 'saved' : 'save'),
          iconSize: 20,
          color: saved ? colors.primary : muted,
          icon: Icon(saved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded),
        ),
        IconButton(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: '“${quote.text}”\n${quote.by}'));
            if (context.mounted) showMessage(context, context.tr('quote_copied'));
          },
          tooltip: context.tr('copy'),
          iconSize: 18,
          color: muted,
          icon: const Icon(Icons.copy_rounded),
        ),
      ],
    );
  }
}

void openQuotes(BuildContext context, {bool savedOnly = false}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (context) {
      final quotes = savedOnly ? context.watch<StoryStore>().savedQuotes : dailyQuotes;
      return Scaffold(
        appBar: AppBar(title: Text(context.tr(savedOnly ? 'saved_quotes' : 'popular_quotes'))),
        body: quotes.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  context.tr('no_saved_quotes'),
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.only(bottom: 40),
                itemCount: quotes.length,
                separatorBuilder: (_, _) => const Divider(indent: 36, endIndent: 36),
                itemBuilder: (_, i) => QuoteView(quote: quotes[i]),
              ),
      );
    },
  ),
);

/// Нүүр, Профайл дахь нэг мөр: дараалан уншсан өдөр ба энэ долоо хоног (Даваагаас Ням)
class StreakRow extends StatelessWidget {
  const StreakRow({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final store = context.watch<StoryStore>();
    final now = DateTime.now();
    final streak = store.streak;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(
            Icons.local_fire_department_outlined,
            size: 26,
            color: streak > 0 ? colors.primary : colors.onSurface.withValues(alpha: 0.4),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  streak == 0 ? context.tr('streak_title') : '$streak ${context.tr('streak_days')}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                MetaText(
                  store.bestStreak == 0
                      ? context.tr('streak_start')
                      : '${context.tr('streak_best')}: ${store.bestStreak}',
                ),
              ],
            ),
          ),
          for (var i = 1; i <= 7; i++)
            Container(
              width: 9,
              height: 9,
              margin: const EdgeInsets.only(left: 7),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: store.readOn(DateTime(now.year, now.month, now.day - now.weekday + i))
                    ? colors.primary
                    : null,
                border: Border.all(
                  color: i == now.weekday
                      ? colors.primary
                      : colors.onSurface.withValues(alpha: 0.25),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
