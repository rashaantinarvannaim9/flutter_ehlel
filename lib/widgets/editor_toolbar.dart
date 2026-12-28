import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';

import '../l10n/app_localizations.dart';
import 'story_rich_text.dart';

const _sizes = <double>[8, 10, 11, 12, 14, 16, 18, 20, 22, 24, 28, 32, 36, 48];

// Цайвар, бараан цаасны аль алинд нь уншигдах өнгөнүүд
const _textColors = ['#C4776B', '#D0564A', '#B8892F', '#839958', '#2F8A9C', '#8F74B8', '#87907F'];
const _highlights = ['#66D3968C', '#66E0C54F', '#66839958', '#664FA3B5', '#668F74B8'];

/// Word-ийн лент шиг хэлбэржүүлэх хэрэгсэл
class EditorToolbar extends StatelessWidget {
  const EditorToolbar({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.leading,
  });

  final QuillController controller;
  final FocusNode focusNode;

  /// Товчнуудын эхэнд байх нэмэлт товч (AI)
  final Widget leading;

  void _apply(Attribute<dynamic> attribute) {
    controller.formatSelection(attribute);
    focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      shape: Border.symmetric(horizontal: BorderSide(color: colors.outline)),
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final style = controller.getSelectionStyle().attributes;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: Row(
                  children: [
                    Expanded(flex: 5, child: _fontMenu(context, style)),
                    const SizedBox(width: 8),
                    Expanded(flex: 4, child: _headingMenu(context, style)),
                    const SizedBox(width: 8),
                    _sizeControl(context, style),
                  ],
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                child: Row(children: _buttons(context, style)),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _box(BuildContext context, Widget child) => Container(
    height: 40,
    padding: const EdgeInsets.only(left: 10, right: 4),
    decoration: BoxDecoration(
      border: Border.all(color: Theme.of(context).colorScheme.outline),
      borderRadius: BorderRadius.circular(8),
    ),
    child: child,
  );

  Widget _menuLabel(BuildContext context, String text, [String? family]) => _box(
    context,
    Row(
      children: [
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: family,
              fontSize: 14,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        const Icon(Icons.arrow_drop_down_rounded, size: 22),
      ],
    ),
  );

  Widget _fontMenu(BuildContext context, Map<String, Attribute<dynamic>> style) {
    final family = style[Attribute.font.key]?.value as String? ?? defaultStoryFont;
    final label = storyFonts
        .where((font) => font.family == family)
        .map((font) => font.label)
        .firstOrNull;
    return PopupMenuButton<String>(
      tooltip: context.tr('font'),
      initialValue: family,
      onSelected: (value) => _apply(Attribute.clone(Attribute.font, value)),
      itemBuilder: (_) => [
        for (final font in storyFonts)
          PopupMenuItem(
            value: font.family,
            child: Text(font.label, style: TextStyle(fontFamily: font.family, fontSize: 17)),
          ),
      ],
      child: _menuLabel(context, label ?? family, family),
    );
  }

  Widget _headingMenu(BuildContext context, Map<String, Attribute<dynamic>> style) {
    final level = style[Attribute.header.key]?.value as int? ?? 0;
    String name(int level) => context.tr(level == 0 ? 'style_normal' : 'style_heading_$level');
    return PopupMenuButton<int>(
      tooltip: context.tr('text_style'),
      initialValue: level,
      onSelected: (value) => _apply(Attribute.clone(Attribute.header, value == 0 ? null : value)),
      itemBuilder: (_) => [
        for (final item in [0, 1, 2, 3])
          PopupMenuItem(
            value: item,
            child: Text(
              name(item),
              style: TextStyle(
                fontFamily: defaultStoryFont,
                fontSize: headingSizes[item] ?? 16,
                fontWeight: item == 0 ? FontWeight.w400 : FontWeight.w700,
              ),
            ),
          ),
      ],
      child: _menuLabel(context, name(level)),
    );
  }

  Widget _sizeControl(BuildContext context, Map<String, Attribute<dynamic>> style) {
    final size =
        double.tryParse('${style[Attribute.size.key]?.value}') ??
        headingSizes[style[Attribute.header.key]?.value] ??
        defaultStorySize;
    void set(double value) => _apply(Attribute.clone(Attribute.size, '${value.round()}'));
    final smaller = _sizes.where((value) => value < size).lastOrNull;
    final larger = _sizes.where((value) => value > size).firstOrNull;
    Widget step(IconData icon, String tooltip, double? value) => IconButton(
      tooltip: context.tr(tooltip),
      onPressed: value == null ? null : () => set(value),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 34, height: 40),
      style: const ButtonStyle(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
      icon: Icon(icon, size: 18),
    );
    return Container(
      height: 40,
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          step(Icons.remove_rounded, 'size_smaller', smaller),
          PopupMenuButton<double>(
            tooltip: context.tr('text_size'),
            initialValue: size,
            onSelected: set,
            itemBuilder: (_) => [
              for (final value in _sizes)
                PopupMenuItem(value: value, height: 40, child: Text('${value.round()}')),
            ],
            child: SizedBox(
              width: 26,
              height: 40,
              child: Center(
                child: Text(
                  '${size.round()}',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
          step(Icons.add_rounded, 'size_larger', larger),
        ],
      ),
    );
  }

  List<Widget> _buttons(BuildContext context, Map<String, Attribute<dynamic>> style) {
    final colors = Theme.of(context).colorScheme;

    Widget button(IconData icon, String tooltip, VoidCallback onTap, {bool selected = false}) =>
        IconButton(
          tooltip: context.tr(tooltip),
          isSelected: selected,
          onPressed: onTap,
          constraints: const BoxConstraints.tightFor(width: 42, height: 40),
          padding: EdgeInsets.zero,
          style: IconButton.styleFrom(
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            foregroundColor: colors.onSurface,
            backgroundColor: selected ? colors.primary.withValues(alpha: 0.24) : null,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          icon: Icon(icon, size: 22),
        );

    // Дахин дарахад буцаж арилдаг товч
    Widget toggle(IconData icon, String tooltip, Attribute<dynamic> attribute) {
      final selected = style[attribute.key]?.value == attribute.value;
      return button(
        icon,
        tooltip,
        () => _apply(selected ? Attribute.clone(attribute, null) : attribute),
        selected: selected,
      );
    }

    Widget align(IconData icon, String tooltip, Attribute<dynamic> attribute) {
      final current = style[Attribute.align.key]?.value;
      final isLeft = attribute == Attribute.leftAlignment;
      return button(
        icon,
        tooltip,
        () => _apply(isLeft ? Attribute.clone(attribute, null) : attribute),
        selected: current == attribute.value || (isLeft && current == null),
      );
    }

    final divider = Container(
      width: 1,
      height: 24,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: colors.outline,
    );

    return [
      leading,
      divider,
      toggle(Icons.format_bold_rounded, 'bold', Attribute.bold),
      toggle(Icons.format_italic_rounded, 'italic', Attribute.italic),
      toggle(Icons.format_underline_rounded, 'underline', Attribute.underline),
      toggle(Icons.format_strikethrough_rounded, 'strikethrough', Attribute.strikeThrough),
      divider,
      _colorMenu(
        context,
        Icons.format_color_text_rounded,
        'text_color',
        _textColors,
        Attribute.color,
        style,
      ),
      _colorMenu(
        context,
        Icons.border_color_rounded,
        'highlight',
        _highlights,
        Attribute.background,
        style,
      ),
      divider,
      align(Icons.format_align_left_rounded, 'align_left', Attribute.leftAlignment),
      align(Icons.format_align_center_rounded, 'align_center', Attribute.centerAlignment),
      align(Icons.format_align_right_rounded, 'align_right', Attribute.rightAlignment),
      align(Icons.format_align_justify_rounded, 'align_justify', Attribute.justifyAlignment),
      divider,
      toggle(Icons.format_list_bulleted_rounded, 'bullet_list', Attribute.ul),
      toggle(Icons.format_list_numbered_rounded, 'number_list', Attribute.ol),
      toggle(Icons.format_quote_rounded, 'quote_block', Attribute.blockQuote),
      button(Icons.format_indent_decrease_rounded, 'indent_less', () {
        controller.indentSelection(false);
        focusNode.requestFocus();
      }),
      button(Icons.format_indent_increase_rounded, 'indent_more', () {
        controller.indentSelection(true);
        focusNode.requestFocus();
      }),
      divider,
      button(Icons.format_clear_rounded, 'clear_format', () {
        for (final attribute in style.values) {
          controller.formatSelection(Attribute.clone(attribute, null));
        }
        focusNode.requestFocus();
      }),
    ];
  }

  Widget _colorMenu(
    BuildContext context,
    IconData icon,
    String tooltip,
    List<String> options,
    Attribute<dynamic> attribute,
    Map<String, Attribute<dynamic>> style,
  ) {
    final colors = Theme.of(context).colorScheme;
    final current = style[attribute.key]?.value as String?;
    return PopupMenuButton<String>(
      tooltip: context.tr(tooltip),
      onSelected: (value) => _apply(Attribute.clone(attribute, value.isEmpty ? null : value)),
      itemBuilder: (_) => [
        PopupMenuItem(value: '', child: Text(context.tr('color_none'))),
        PopupMenuItem(
          enabled: false,
          child: Builder(
            builder: (menu) => Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final hex in options)
                  InkResponse(
                    radius: 24,
                    onTap: () => Navigator.pop(menu, hex),
                    child: Container(
                      width: 34,
                      height: 34,
                      margin: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: _parse(hex, colors.onSurface),
                        shape: BoxShape.circle,
                        border: Border.all(
                          width: hex == current ? 3 : 1,
                          color: hex == current ? colors.onSurface : colors.outline,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
      child: SizedBox(
        width: 42,
        height: 40,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: colors.onSurface),
            const SizedBox(height: 2),
            Container(
              width: 20,
              height: 4,
              color: current == null ? colors.onSurface : _parse(current, colors.onSurface),
            ),
          ],
        ),
      ),
    );
  }

  static Color _parse(String hex, Color fallback) {
    final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
    if (value == null) return fallback;
    return Color(hex.length == 7 ? value | 0xFF000000 : value);
  }
}
