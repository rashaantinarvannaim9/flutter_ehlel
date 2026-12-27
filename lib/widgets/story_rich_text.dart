import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';

/// Энгийн бичвэрийн хэмжээ, Word-ийн адил point (pt)-ээр
const double defaultStorySize = 14;

/// Энгийн бичвэр дэлгэц дээр хэдэн пиксел байх. Уншигч үүнийг өөрчилж болно.
const double _editorPixels = 18;
const String defaultStoryFont = 'Lora';

/// Бичих үед сонгож болох фонтууд. Бүгд Ө, Ү үсэгтэй.
const storyFonts = <({String family, String label})>[
  (family: 'Lora', label: 'Lora'),
  (family: 'Tinos', label: 'Tinos (Times)'),
  (family: 'Arimo', label: 'Arimo (Arial)'),
  (family: 'Carlito', label: 'Carlito (Calibri)'),
  (family: 'PT Serif', label: 'PT Serif'),
  (family: 'Playfair Display', label: 'Playfair Display'),
  (family: 'Comfortaa', label: 'Comfortaa'),
  (family: 'Caveat', label: 'Caveat'),
  (family: 'PT Mono', label: 'PT Mono'),
];

/// Гарчгийн хэмжээ (pt): 1 = том, 2 = дунд, 3 = жижиг
const headingSizes = <int, double>{1: 22, 2: 18, 3: 16};

/// Хадгалсан pt хэмжээг дэлгэцийн пиксел болгоно. [size] нь энгийн бичвэрийн пиксел.
TextStyle Function(Attribute<dynamic>) storySizeBuilder([
  double size = _editorPixels,
]) => (attribute) {
  final points = attribute.key == Attribute.size.key ? double.tryParse('${attribute.value}') : null;
  return points == null ? const TextStyle() : TextStyle(fontSize: points * size / defaultStorySize);
};

/// Хадгалсан хэлбэржүүлэлтийг нээнэ. Хуучин, энгийн бичвэртэй түүх ч нээгдэнэ.
Document storyDocument(String body, String? delta) {
  if (delta != null) {
    try {
      return Document.fromJson(jsonDecode(delta) as List);
    } catch (_) {
      // Эвдэрсэн бол доорх энгийн бичвэрийг харуулна.
    }
  }
  // insert() биш fromJson: эс бөгөөс "Буцаах" товч хуучин түүхийг бүхэлд нь арилгана.
  return Document.fromJson([
    {'insert': '$body\n'},
  ]);
}

DefaultStyles storyStyles(BuildContext context, {double size = _editorPixels}) {
  final colors = Theme.of(context).colorScheme;
  final scale = size / defaultStorySize;
  final base = TextStyle(
    fontFamily: defaultStoryFont,
    fontSize: size,
    height: 1.6,
    color: colors.onSurface,
    decoration: TextDecoration.none,
  );
  const none = HorizontalSpacing.zero;
  const line = VerticalSpacing(0, 6);
  DefaultTextBlockStyle block(TextStyle style, [VerticalSpacing spacing = line]) =>
      DefaultTextBlockStyle(style, none, spacing, VerticalSpacing.zero, null);
  DefaultTextBlockStyle heading(int level) => block(
    base.copyWith(fontSize: headingSizes[level]! * scale, height: 1.3, fontWeight: FontWeight.w700),
    const VerticalSpacing(12, 6),
  );

  return DefaultStyles(
    paragraph: block(base),
    h1: heading(1),
    h2: heading(2),
    h3: heading(3),
    placeHolder: block(base.copyWith(color: colors.onSurface.withValues(alpha: 0.5))),
    lists: DefaultListBlockStyle(base, none, line, VerticalSpacing.zero, null, null),
    leading: block(base, VerticalSpacing.zero),
    quote: DefaultTextBlockStyle(
      base.copyWith(fontStyle: FontStyle.italic),
      const HorizontalSpacing(14, 0),
      const VerticalSpacing(6, 10),
      VerticalSpacing.zero,
      BoxDecoration(
        border: Border(left: BorderSide(width: 3, color: colors.primary)),
      ),
    ),
    color: colors.onSurface,
  );
}

/// Хэлбэржүүлсэн түүхийг унших горимоор харуулна.
class StoryRichText extends StatefulWidget {
  const StoryRichText({super.key, required this.body, required this.delta, required this.size});

  final String body;
  final String? delta;
  final double size;

  @override
  State<StoryRichText> createState() => _StoryRichTextState();
}

class _StoryRichTextState extends State<StoryRichText> {
  late QuillController _controller = _create();
  final _focus = FocusNode();
  final _scroll = ScrollController();

  QuillController _create() => QuillController(
    document: storyDocument(widget.body, widget.delta),
    selection: const TextSelection.collapsed(offset: 0),
    readOnly: true,
  );

  @override
  void didUpdateWidget(StoryRichText old) {
    super.didUpdateWidget(old);
    if (old.delta == widget.delta && old.body == widget.body) return;
    final previous = _controller;
    _controller = _create();
    WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => QuillEditor(
    controller: _controller,
    focusNode: _focus,
    scrollController: _scroll,
    config: QuillEditorConfig(
      scrollable: false,
      showCursor: false,
      customStyles: storyStyles(context, size: widget.size),
      customStyleBuilder: storySizeBuilder(widget.size),
    ),
  );
}
