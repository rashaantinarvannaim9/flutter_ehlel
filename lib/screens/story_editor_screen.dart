import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/discover_models.dart';
import '../services/story_files.dart';
import '../state/story_store.dart';
import '../widgets/book_cover.dart';
import '../widgets/common_widgets.dart';
import '../widgets/cover_picker.dart';
import '../widgets/editor_toolbar.dart';
import '../widgets/story_rich_text.dart';
import 'ai_screen.dart';

void openEditor(BuildContext context, [UserStory? story]) {
  Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => StoryEditorScreen(story: story)));
}

class StoryEditorScreen extends StatefulWidget {
  const StoryEditorScreen({super.key, this.story});

  final UserStory? story;

  @override
  State<StoryEditorScreen> createState() => _StoryEditorScreenState();
}

class _StoryEditorScreenState extends State<StoryEditorScreen> {
  late final StoryStore _store = context.read<StoryStore>();
  late final _title = TextEditingController(text: widget.story?.title);
  late final _body = QuillController(
    document: storyDocument(widget.story?.body ?? '', widget.story?.delta),
    selection: const TextSelection.collapsed(offset: 0),
    // Гаднаас хуулсан текст манай фонт, өнгөөр орно (хар үсэг бараан горимд алга болохгүй).
    config: const QuillControllerConfig(
      // ignore: experimental_member_use
      clipboardConfig: QuillClipboardConfig(enableExternalRichPaste: false),
    ),
  );
  final _bodyFocus = FocusNode();
  final _scroll = ScrollController();
  StreamSubscription<DocChange>? _changes;
  late final String _id = widget.story?.id ?? newStoryId();
  late String _genre = widget.story?.genre ?? 'Fantasy';
  late bool _published = widget.story?.published ?? false;
  late String? _cover = widget.story?.cover;
  bool _uploading = false;
  late final _chapter = TextEditingController(text: widget.story?.chapter);
  late final String? _bookId = widget.story?.bookId;
  late final int _part = widget.story?.part ?? 1;
  Timer? _timer;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    _changes = _body.changes.listen((_) => _changed());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _changes?.cancel();
    _title.dispose();
    _chapter.dispose();
    _body.dispose();
    _bodyFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Quill баримтын төгсгөлд үргэлж нэг хоосон мөр нэмдэг тул хасна.
  String get _text {
    final text = _body.document.toPlainText();
    return text.endsWith('\n') ? text.substring(0, text.length - 1) : text;
  }

  bool get _isEmpty => _title.text.trim().isEmpty && _text.trim().isEmpty;

  void _changed() {
    setState(() => _dirty = true);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 500), _save);
  }

  void _save() {
    _timer?.cancel();
    if (!_dirty) return;
    // Шинэ, хоосон ноорог үүсгэхгүй. Байсан түүхийг хоосолсон бол хадгална.
    if (_isEmpty && _store.userStory(_id) == null) return;
    final title = _title.text.trim();
    final saving = _store.saveStory(
      UserStory(
        id: _id,
        title: title.isEmpty ? context.tr('untitled') : title,
        body: _text,
        delta: jsonEncode(_body.document.toDelta().toJson()),
        genre: _genre,
        updatedAt: DateTime.now(),
        published: _published,
        cover: _cover,
        bookId: _bookId,
        part: _part,
        chapter: _chapter.text.trim(),
      ),
    );
    if (mounted) setState(() => _dirty = false);
    // Browser-ийн санах ой дүүрвэл "Хадгалсан" гэж худал харуулахгүй.
    saving.catchError((Object _) {
      if (!mounted) return;
      setState(() => _dirty = true);
      showMessage(context, context.tr('story_too_big'));
    });
  }

  Future<void> _togglePublish() async {
    if (!_published && (_title.text.trim().isEmpty || _text.trim().isEmpty)) {
      showMessage(context, context.tr('publish_needs_text'));
      return;
    }
    _published = !_published;
    _dirty = true;
    _save();
    await _store.sendNow();
    if (!mounted) return;
    showMessage(
      context,
      context.tr(
        !_store.isSent(_id)
            ? 'publish_waiting'
            : _published
            ? (_store.cloud == null ? 'publish_done' : 'publish_done_online')
            : 'unpublish_done',
      ),
    );
  }

  Future<void> _changeCover() async {
    final cloud = _store.cloud;
    if (_uploading) return;
    final uid = cloud?.userId;
    final choice = await pickCover(
      context,
      title: _title.text.trim(),
      genre: _genre,
      canUpload: uid != null,
    );
    if (choice == null || !mounted) return;
    var cover = choice.cover;
    if (choice.photo case final photo?) {
      setState(() => _uploading = true);
      try {
        cover = await cloud!.uploadCover(uid!, photo);
      } catch (error) {
        debugPrint('Хавтас илгээж чадсангүй: $error');
        if (mounted) showMessage(context, context.tr('cover_failed'));
        return;
      } finally {
        if (mounted) setState(() => _uploading = false);
      }
      if (!mounted) return;
    }
    final old = _cover;
    if (cover == old) return;
    _cover = cover;
    _changed();
    _save();
    await _store.sendNow();
    if (_store.isSent(_id)) await _store.discardCover(old);
  }

  Future<void> _addPart() async {
    // Сервер бүлгийг хадгалж чадахгүй бол дараагийн шинэчлэлтэд холбоо нь алга болно.
    if (_store.cloud?.hasBooks == false) {
      showMessage(context, context.tr('chapters_not_ready'));
      return;
    }
    _save();
    final story = _store.userStory(_id);
    if (story == null) return;
    final next = await _store.newPart(story);
    if (!mounted) return;
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute<void>(builder: (_) => StoryEditorScreen(story: next)));
  }

  void _openAi(AIToolItem tool) {
    final selection = _body.selection;
    final all = _body.document.toPlainText();
    final end = all.length - 1;
    var (start, length) = (end, 0);
    var text = '';
    if (tool.id == 'improve') {
      if (selection.isCollapsed) {
        showMessage(context, context.tr('ai_select_first'));
        return;
      }
      start = selection.start.clamp(0, end);
      length = selection.end.clamp(0, end) - start;
      text = all.substring(start, start + length);
    } else if (tool.id == 'continue') {
      text = _text;
    }
    openAiTool(
      context,
      tool,
      text: text,
      onInsert: (result) {
        final inserted = length > 0 || _text.trim().isEmpty ? result : '\n$result';
        _body.replaceText(
          start,
          length,
          inserted,
          TextSelection.collapsed(offset: start + inserted.length),
        );
      },
    );
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('delete_title')),
        content: Text(context.tr('delete_body')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    _timer?.cancel();
    _dirty = false;
    _store.deleteStory(_id);
    Navigator.pop(context);
  }

  void _exportWord() {
    saveWordFile(context, title: _title.text.trim(), ops: _body.document.toDelta().toJson());
  }

  Widget _menuItem(IconData icon, String label) => Row(
    children: [
      Icon(icon, size: 22),
      const SizedBox(width: 12),
      Flexible(child: Text(context.tr(label))),
    ],
  );

  InputDecoration _plain(String hint, TextStyle style) => InputDecoration(
    hintText: hint,
    hintStyle: style.copyWith(color: style.color!.withValues(alpha: 0.5)),
    filled: false,
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: InputBorder.none,
    contentPadding: const EdgeInsets.symmetric(vertical: 8),
  );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final store = context.watch<StoryStore>();
    final saved = store.userStory(_id);
    final exists = saved != null;
    final inBook = _part > 1 || (saved != null && store.isBook(saved));
    final words = RegExp(r'\S+').allMatches(_text).length;
    final characters = _text.replaceAll('\n', '').characters.length;
    final titleStyle = TextStyle(
      fontFamily: 'Lora',
      fontSize: 28,
      height: 1.25,
      fontWeight: FontWeight.w600,
      color: colors.onSurface,
    );

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _save();
      },
      child: Scaffold(
        appBar: AppBar(
          actions: [
            ListenableBuilder(
              listenable: _body,
              builder: (context, _) => Row(
                children: [
                  IconButton(
                    tooltip: context.tr('undo'),
                    onPressed: _body.hasUndo ? _body.undo : null,
                    icon: const Icon(Icons.undo_rounded),
                  ),
                  IconButton(
                    tooltip: context.tr('redo'),
                    onPressed: _body.hasRedo ? _body.redo : null,
                    icon: const Icon(Icons.redo_rounded),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: _togglePublish,
              child: Text(context.tr(_published ? 'unpublish' : 'publish')),
            ),
            PopupMenuButton<VoidCallback>(
              tooltip: context.tr('more'),
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _exportWord,
                  enabled: !_isEmpty,
                  child: _menuItem(Icons.download_rounded, 'docx_save'),
                ),
                if (exists)
                  PopupMenuItem(
                    value: _addPart,
                    child: _menuItem(Icons.playlist_add_rounded, 'add_chapter'),
                  ),
                if (exists)
                  PopupMenuItem(
                    value: _delete,
                    child: _menuItem(Icons.delete_outline_rounded, 'delete'),
                  ),
              ],
            ),
          ],
        ),
        body: Column(
          children: [
            EditorToolbar(
              controller: _body,
              focusNode: _bodyFocus,
              leading: !aiEnabled
                  ? null
                  : PopupMenuButton<AIToolItem>(
                      tooltip: context.tr('ai_assist'),
                      onSelected: _openAi,
                      itemBuilder: (_) => [
                        for (final tool in DiscoverSampleData.aiTools)
                          PopupMenuItem(value: tool, child: Text(tool.title)),
                      ],
                      child: SizedBox(
                        width: 42,
                        height: 40,
                        child: Icon(Icons.auto_awesome_rounded, size: 22, color: colors.primary),
                      ),
                    ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 24),
                child: _page(context, titleStyle, inBook),
              ),
            ),
            Material(
              color: colors.surface,
              shape: Border(top: BorderSide(color: colors.outline)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
                child: Row(
                  children: [
                    MetaText(
                      '$words ${context.tr('words').toLowerCase()} · '
                      '$characters ${context.tr('characters').toLowerCase()}',
                    ),
                    const Spacer(),
                    if (exists && !_dirty)
                      MetaText(context.tr(_store.isSent(_id) ? 'saved' : 'saved_here')),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Word-ийн хуудас шиг цаас
  Widget _page(BuildContext context, TextStyle titleStyle, bool inBook) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: colors.outline),
        boxShadow: const [
          BoxShadow(blurRadius: 12, offset: Offset(0, 3), color: Color(0x1F000000)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _title,
                  onChanged: (_) => _changed(),
                  maxLines: null,
                  inputFormatters: [LengthLimitingTextInputFormatter(UserStory.maxTitleLength)],
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _bodyFocus.requestFocus(),
                  style: titleStyle,
                  decoration: _plain(context.tr('story_title'), titleStyle),
                ),
              ),
              const SizedBox(width: 12),
              Tooltip(
                message: context.tr('cover_title'),
                child: GestureDetector(
                  onTap: _changeCover,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      BookCover(
                        title: _title.text.trim(),
                        genre: _genre,
                        cover: _store.coverUrl(_cover),
                        width: 60,
                      ),
                      if (_uploading)
                        const CircularProgressIndicator()
                      else
                        Positioned(
                          right: 4,
                          bottom: 4,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: colors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.edit_rounded, size: 12, color: colors.onPrimary),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: DropdownButton<String>(
              value: _genre,
              underline: const SizedBox.shrink(),
              borderRadius: BorderRadius.circular(14),
              dropdownColor: colors.surface,
              style: TextStyle(fontSize: 14, color: colors.onSurface),
              items: [
                for (final genre in storyGenres)
                  DropdownMenuItem(value: genre, child: Text(context.l10n.genre(genre))),
              ],
              onChanged: (value) {
                _genre = value!;
                _changed();
              },
            ),
          ),
          if (inBook)
            Row(
              children: [
                Text(
                  context.l10n.part(_part),
                  style: TextStyle(fontWeight: FontWeight.w600, color: colors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _chapter,
                    onChanged: (_) => _changed(),
                    inputFormatters: [LengthLimitingTextInputFormatter(200)],
                    style: TextStyle(fontFamily: 'Lora', fontSize: 18, color: colors.onSurface),
                    decoration: _plain(
                      context.tr('chapter_name'),
                      TextStyle(fontFamily: 'Lora', fontSize: 18, color: colors.onSurface),
                    ),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 8),
          QuillEditor(
            controller: _body,
            focusNode: _bodyFocus,
            scrollController: _scroll,
            config: QuillEditorConfig(
              scrollable: false,
              minHeight: 420,
              placeholder: context.tr('body_hint'),
              customStyles: storyStyles(context),
              customStyleBuilder: storySizeBuilder(),
              // Хэрэгслийн товч дарахад бичиж буй газраа алдахгүй.
              onTapOutsideEnabled: false,
            ),
          ),
        ],
      ),
    );
  }
}
