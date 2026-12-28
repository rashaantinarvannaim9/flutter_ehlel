import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/discover_models.dart';
import '../services/cloud.dart';
import '../state/story_store.dart';
import '../widgets/common_widgets.dart';
import 'story_editor_screen.dart';

void openAiTool(
  BuildContext context,
  AIToolItem tool, {
  String text = '',
  ValueChanged<String>? onInsert,
}) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => AiScreen(tool: tool, text: text, onInsert: onInsert),
    ),
  );
}

/// Нэг AI хэрэгсэл: бичвэр оруулна, хариуг нь хуулна эсвэл түүхдээ оруулна.
class AiScreen extends StatefulWidget {
  const AiScreen({super.key, required this.tool, this.text = '', this.onInsert});

  final AIToolItem tool;
  final String text;

  /// Засварлагчаас нээсэн бол хариуг түүхэнд оруулна. Үгүй бол шинэ ноорог болгоно.
  final ValueChanged<String>? onInsert;

  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  static const _maxInput = 12000;

  late final StoryStore _store = context.read<StoryStore>();
  late final bool _shortened = _isContinue && widget.text.length > _maxInput;
  late final _input = TextEditingController(
    // Үргэлжлүүлэхэд түүхийн төгсгөл хамгийн чухал.
    text: _shortened ? _tail(widget.text) : widget.text,
  );
  String? _result;
  bool _busy = false;

  bool get _isContinue => widget.tool.id == 'continue';

  /// Үгийн дундаас эхлэхгүй.
  static String _tail(String text) {
    final tail = text.substring(text.length - _maxInput);
    final space = tail.indexOf(RegExp(r'\s'));
    return space < 0 ? tail : tail.substring(space + 1);
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final text = _input.text.trim();
    if (text.isEmpty && widget.tool.id != 'ideas') {
      showMessage(context, context.tr('ai_needs_text'));
      return;
    }
    if (text.length > _maxInput) {
      showMessage(context, context.tr('ai_too_long'));
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      final cloud = _store.cloud;
      if (cloud == null) throw const AiFailure('not_ready');
      final result = await cloud.askAi(widget.tool.id, text);
      if (mounted) setState(() => _result = result);
    } on AiFailure catch (error) {
      if (mounted) showMessage(context, context.tr('ai_${error.code}'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _use() async {
    final result = _result!;
    if (widget.onInsert != null) {
      Navigator.pop(context);
      widget.onInsert!(result);
      return;
    }
    final story = UserStory(
      id: newStoryId(),
      title: context.tr('untitled'),
      body: result,
      genre: 'Fantasy',
      updatedAt: DateTime.now(),
    );
    try {
      await _store.saveStory(story);
    } catch (_) {
      await _store.deleteStory(story.id).catchError((Object _) {});
      if (mounted) showMessage(context, context.tr('story_too_big'));
      return;
    }
    if (mounted) openEditor(context, story);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final result = _result;
    return Scaffold(
      appBar: AppBar(title: Text(widget.tool.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _input,
              minLines: 4,
              maxLines: 10,
              readOnly: _busy,
              decoration: InputDecoration(hintText: context.tr('ai_hint_${widget.tool.id}')),
            ),
            const SizedBox(height: 10),
            Text(
              context.tr(_shortened ? 'ai_note_short' : 'ai_note'),
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: colors.onSurface.withValues(alpha: 0.68),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _run,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              child: Text(
                context.tr(
                  _busy
                      ? 'ai_thinking'
                      : result == null
                      ? 'ai_run'
                      : 'ai_again',
                ),
              ),
            ),
            if (_busy) ...[const SizedBox(height: 16), const LinearProgressIndicator()],
            if (result != null) ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.outline),
                ),
                child: SelectableText(
                  result,
                  style: TextStyle(
                    fontFamily: 'Lora',
                    fontSize: 16,
                    height: 1.65,
                    color: colors.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () async {
                              await Clipboard.setData(ClipboardData(text: result));
                              if (context.mounted) showMessage(context, context.tr('ai_copied'));
                            },
                      child: Text(context.tr('copy')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _busy ? null : _use,
                      child: Text(
                        context.tr(widget.onInsert == null ? 'ai_new_story' : 'ai_insert'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
