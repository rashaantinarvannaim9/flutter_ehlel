import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// Word (.docx) файл ба редакторын хэлбэржүүлэлт (Quill Delta) хоорондын хөрвүүлэгч.
///
/// .docx нь дотроо XML файлуудтай zip архив. Бичвэр `word/document.xml`-д байдаг.

const docxMimeType = 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';

/// Редакторын үндсэн хэмжээ, гарчгийн хэмжээ pt-ээр (story_rich_text.dart-тай ижил)
const _bodySize = 14.0;
const _headingSizes = <int, double>{1: 22, 2: 18, 3: 16};

/// Аппын фонт → Word дээр байдаг ижил хэмжээст фонт
const _wordFonts = {'Tinos': 'Times New Roman', 'Arimo': 'Arial', 'Carlito': 'Calibri'};

/// Word-ийн фонт → аппын фонт. Энд байхгүй фонт үндсэн фонтоор (Lora) харагдана.
const _appFonts = {
  'times new roman': 'Tinos',
  'times': 'Tinos',
  'tinos': 'Tinos',
  'arial': 'Arimo',
  'helvetica': 'Arimo',
  'helvetica neue': 'Arimo',
  'aptos': 'Arimo',
  'segoe ui': 'Arimo',
  'arimo': 'Arimo',
  'calibri': 'Carlito',
  'calibri light': 'Carlito',
  'carlito': 'Carlito',
  'cambria': 'PT Serif',
  'georgia': 'PT Serif',
  'pt serif': 'PT Serif',
  'playfair display': 'Playfair Display',
  'comfortaa': 'Comfortaa',
  'caveat': 'Caveat',
  'courier new': 'PT Mono',
  'courier': 'PT Mono',
  'consolas': 'PT Mono',
  'pt mono': 'PT Mono',
};

class ImportedDocx {
  const ImportedDocx({
    required this.title,
    required this.body,
    required this.delta,
    required this.skippedContent,
  });

  /// "Title" хэв маягтай эхний мөр. Байхгүй бол null.
  final String? title;
  final String body;
  final String delta;

  /// Зураг эсвэл хүснэгт байсан эсэх. Зураг орхигдож, хүснэгт энгийн мөр болно.
  final bool skippedContent;
}

// ---------------------------------------------------------------------------
// Нээх
// ---------------------------------------------------------------------------

/// Файл .docx биш эсвэл эвдэрсэн бол алдаа шиднэ.
ImportedDocx importDocx(Uint8List bytes) => _Importer(ZipDecoder().decodeBytes(bytes)).run();

typedef _Props = Map<String, Object?>;

class _Style {
  _Style(this.name, this.basedOn, this.run, this.paragraph);

  final String name;
  final String? basedOn;
  final _Props run;
  final _Props paragraph;
}

class _Importer {
  _Importer(this.archive);

  static const _maxPartBytes = 40 * 1024 * 1024;

  final Archive archive;
  final _styles = <String, _Style>{};
  final _themeFonts = <String, String>{};
  final _abstractFormats = <String, Map<int, String>>{};
  final _numbers = <String, String>{};
  final _ops = <Map<String, dynamic>>[];
  _Props _defaults = const {};
  String? _defaultStyle;
  String? _title;
  bool _skipped = false;
  bool _started = false;

  XmlElement? _part(String path) {
    final file = archive.findFile(path);
    if (file == null) return null;
    if (file.size > _maxPartBytes) throw const FormatException('docx part too large');
    return XmlDocument.parse(utf8.decode(file.readBytes()!)).rootElement;
  }

  ImportedDocx run() {
    final document = _part('word/document.xml');
    final body = document == null ? null : _child(document, 'body');
    if (body == null) throw const FormatException('not a docx file');
    _readTheme();
    _readStyles();
    _readNumbering();
    _readBlocks(body);
    if (_ops.isEmpty) _ops.add({'insert': '\n'});
    final text = _ops.map((op) => op['insert'] as String).join();
    return ImportedDocx(
      title: _title,
      body: text.substring(0, text.length - 1),
      delta: jsonEncode(_ops),
      skippedContent: _skipped,
    );
  }

  static XmlElement? _child(XmlElement? parent, String name) =>
      parent?.childElements.where((element) => element.name.local == name).firstOrNull;

  static String? _val(XmlElement? parent, String name) =>
      _child(parent, name)?.getAttribute('w:val');

  static bool _on(XmlElement element) =>
      !const {'0', 'false', 'off', 'none'}.contains(element.getAttribute('w:val'));

  void _readTheme() {
    final theme = _part('word/theme/theme1.xml');
    if (theme == null) return;
    for (final (tag, key) in [('majorFont', 'major'), ('minorFont', 'minor')]) {
      final font = theme.descendantElements.where((e) => e.name.local == tag).firstOrNull;
      final name = _child(font, 'latin')?.getAttribute('typeface');
      if (name != null) _themeFonts[key] = name;
    }
  }

  void _readStyles() {
    final root = _part('word/styles.xml');
    if (root == null) return;
    final defaults = _child(_child(root, 'docDefaults'), 'rPrDefault');
    _defaults = _runProps(_child(defaults, 'rPr'));
    for (final style in root.childElements.where((e) => e.name.local == 'style')) {
      final id = style.getAttribute('w:styleId');
      if (id == null) continue;
      _styles[id] = _Style(
        (_val(style, 'name') ?? id).toLowerCase(),
        _val(style, 'basedOn'),
        _runProps(_child(style, 'rPr')),
        _paragraphProps(_child(style, 'pPr')),
      );
      if (style.getAttribute('w:type') == 'paragraph' &&
          const {'1', 'true'}.contains(style.getAttribute('w:default'))) {
        _defaultStyle = id;
      }
    }
  }

  void _readNumbering() {
    final root = _part('word/numbering.xml');
    if (root == null) return;
    for (final element in root.childElements) {
      if (element.name.local == 'abstractNum') {
        _abstractFormats[element.getAttribute('w:abstractNumId') ?? ''] = {
          for (final level in element.childElements.where((e) => e.name.local == 'lvl'))
            int.tryParse(level.getAttribute('w:ilvl') ?? '') ?? 0:
                _val(level, 'numFmt') ?? 'decimal',
        };
      } else if (element.name.local == 'num') {
        _numbers[element.getAttribute('w:numId') ?? ''] = _val(element, 'abstractNumId') ?? '';
      }
    }
  }

  /// Эцэг хэв маягаас эхлэн жагсаана.
  List<_Style> _styleChain(String? id) {
    final chain = <_Style>[];
    final seen = <String>{};
    while (id != null && seen.add(id)) {
      final style = _styles[id];
      if (style == null) break;
      chain.insert(0, style);
      id = style.basedOn;
    }
    return chain;
  }

  _Props _runProps(XmlElement? rPr) {
    final props = <String, Object?>{};
    for (final e in rPr?.childElements ?? const <XmlElement>[]) {
      final value = e.getAttribute('w:val');
      switch (e.name.local) {
        case 'b':
          props['bold'] = _on(e);
        case 'i':
          props['italic'] = _on(e);
        case 'u':
          props['underline'] = _on(e);
        case 'strike' || 'dstrike':
          props['strike'] = _on(e);
        case 'vanish':
          props['hidden'] = _on(e);
        case 'color':
          props['color'] = value;
        case 'highlight':
          props['fill'] = value == 'none' ? null : _highlightColors[value];
        case 'shd':
          props['fill'] ??= e.getAttribute('w:fill');
        case 'sz':
          final half = double.tryParse(value ?? '');
          if (half != null) props['size'] = half / 2;
        case 'vertAlign':
          props['script'] = switch (value) {
            'superscript' => 'super',
            'subscript' => 'sub',
            _ => null,
          };
        case 'rStyle':
          props['style'] = value;
        case 'rFonts':
          final theme = e.getAttribute('w:asciiTheme') ?? e.getAttribute('w:hAnsiTheme');
          final font = theme != null
              ? _themeFonts[theme.startsWith('major') ? 'major' : 'minor']
              // Кирилл үсэг hAnsi фонтоор харагддаг
              : e.getAttribute('w:hAnsi') ?? e.getAttribute('w:ascii');
          if (font != null) props['font'] = font;
      }
    }
    return props;
  }

  _Props _paragraphProps(XmlElement? pPr) {
    final props = <String, Object?>{};
    final align = _val(pPr, 'jc');
    if (align != null) {
      props['align'] = switch (align) {
        'center' => 'center',
        'right' || 'end' => 'right',
        'both' || 'distribute' => 'justify',
        _ => null,
      };
    }
    final number = _child(pPr, 'numPr');
    final numId = _val(number, 'numId');
    if (numId != null) props['numId'] = numId;
    final level = int.tryParse(_val(number, 'ilvl') ?? '');
    if (level != null) props['level'] = level;
    final ind = _child(pPr, 'ind');
    final left = double.tryParse(ind?.getAttribute('w:left') ?? ind?.getAttribute('w:start') ?? '');
    if (left != null) props['left'] = left;
    return props;
  }

  void _readBlocks(XmlElement parent) {
    for (final element in parent.childElements) {
      switch (element.name.local) {
        case 'p':
          _readParagraph(element);
        case 'tbl':
          _skipped = true;
          for (final row in element.childElements.where((e) => e.name.local == 'tr')) {
            row.childElements.where((e) => e.name.local == 'tc').forEach(_readBlocks);
          }
        case 'sdt':
          final content = _child(element, 'sdtContent');
          if (content != null) _readBlocks(content);
        case 'ins' || 'customXml':
          _readBlocks(element);
      }
    }
  }

  void _readParagraph(XmlElement paragraph) {
    final pPr = _child(paragraph, 'pPr');
    final chain = _styleChain(_val(pPr, 'pStyle') ?? _defaultStyle);
    final props = <String, Object?>{
      for (final style in chain) ...style.paragraph,
      ..._paragraphProps(pPr),
    };

    var heading = 0;
    var isTitle = false;
    var isQuote = false;
    for (final style in chain) {
      final level = RegExp(r'^heading (\d)').firstMatch(style.name)?.group(1);
      if (level != null) heading = int.parse(level).clamp(1, 3);
      if (style.name == 'title') isTitle = true;
      if (style.name.endsWith('quote')) isQuote = true;
    }

    // Файлын хамгийн эхний "Title" мөр түүхийн нэр болно.
    if (isTitle && !_started) {
      final text = _plainText(paragraph).trim();
      if (text.isNotEmpty) {
        _title = text;
        _started = true;
        return;
      }
    }
    if (isTitle) heading = 1;

    final block = <String, dynamic>{};
    if (props['align'] != null) block['align'] = props['align'];
    final format = _abstractFormats[_numbers[props['numId']]]?[props['level'] as int? ?? 0];
    if (heading > 0) {
      block['header'] = heading;
    } else if (isQuote) {
      block['blockquote'] = true;
    } else if (format != null && format != 'none') {
      block['list'] = format == 'bullet' ? 'bullet' : 'ordered';
      final level = props['level'] as int? ?? 0;
      if (level > 0) block['indent'] = level.clamp(1, 5);
    } else {
      final indent = ((props['left'] as double? ?? 0) / 720).round();
      if (indent > 0) block['indent'] = indent.clamp(1, 5);
    }

    final base = <String, Object?>{..._defaults, for (final style in chain) ...style.run};
    _readRuns(paragraph, base, block, heading: heading, isQuote: isQuote);
    _emit('\n', block);
  }

  static String _plainText(XmlElement element) =>
      element.descendantElements.where((e) => e.name.local == 't').map((e) => e.innerText).join();

  void _readRuns(
    XmlElement parent,
    _Props base,
    Map<String, dynamic> block, {
    required int heading,
    required bool isQuote,
  }) {
    for (final element in parent.childElements) {
      switch (element.name.local) {
        case 'hyperlink' || 'ins' || 'smartTag' || 'fldSimple' || 'customXml' || 'moveTo':
          _readRuns(element, base, block, heading: heading, isQuote: isQuote);
        case 'sdt':
          final content = _child(element, 'sdtContent');
          if (content != null) {
            _readRuns(content, base, block, heading: heading, isQuote: isQuote);
          }
        case 'r':
          final direct = _runProps(_child(element, 'rPr'));
          final props = <String, Object?>{
            ...base,
            for (final style in _styleChain(direct['style'] as String?)) ...style.run,
            ...direct,
          };
          if (props['hidden'] == true) continue;
          final inline = _inline(props, heading, isQuote);
          for (final part in element.childElements) {
            switch (part.name.local) {
              case 't':
                _emit(part.innerText.replaceAll(RegExp(r'[\r\n]+'), ' '), inline);
              case 'tab':
                _emit('\t', inline);
              case 'noBreakHyphen':
                _emit('-', inline);
              case 'cr':
                _emit('\n', block);
              case 'br':
                // Хуудас, багана таслагчийг алгасна.
                final type = part.getAttribute('w:type');
                if (type == null || type == 'textWrapping') _emit('\n', block);
              case 'drawing' || 'pict' || 'object' || 'AlternateContent':
                _skipped = true;
            }
          }
      }
    }
  }

  Map<String, dynamic> _inline(_Props props, int heading, bool isQuote) {
    final size = props['size'] as double? ?? 10;
    final font = _appFonts[(props['font'] as String? ?? '').toLowerCase()];
    final color = _textColor(props['color'] as String?);
    final fill = _highlight(props['fill'] as String?);
    return {
      if (props['bold'] == true && heading == 0) 'bold': true,
      if (props['italic'] == true && !isQuote) 'italic': true,
      if (props['underline'] == true) 'underline': true,
      if (props['strike'] == true) 'strike': true,
      if (props['script'] != null) 'script': props['script'],
      'font': ?font,
      if (size != (_headingSizes[heading] ?? _bodySize)) 'size': _number(size),
      'color': ?color,
      'background': ?fill,
    };
  }

  void _emit(String text, Map<String, dynamic> attributes) {
    if (text.isEmpty) return;
    _started = true;
    if (_ops.isNotEmpty && _sameAttributes(_ops.last['attributes'] as Map?, attributes)) {
      _ops.last['insert'] = '${_ops.last['insert']}$text';
      return;
    }
    _ops.add({'insert': text, if (attributes.isNotEmpty) 'attributes': attributes});
  }

  static bool _sameAttributes(Map<dynamic, dynamic>? a, Map<String, dynamic> b) =>
      (a?.length ?? 0) == b.length && b.entries.every((entry) => a![entry.key] == entry.value);
}

const _highlightColors = {
  'yellow': 'FFFF00',
  'green': '00FF00',
  'cyan': '00FFFF',
  'magenta': 'FF00FF',
  'blue': '0000FF',
  'red': 'FF0000',
  'darkBlue': '000080',
  'darkCyan': '008080',
  'darkGreen': '008000',
  'darkMagenta': '800080',
  'darkRed': '800000',
  'darkYellow': '808000',
  'darkGray': '808080',
  'lightGray': 'C0C0C0',
  'black': '000000',
};

int? _rgb(String? hex) =>
    hex != null && RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex) ? int.parse(hex, radix: 16) : null;

String _hex(int value) => value.toRadixString(16).padLeft(6, '0').toUpperCase();

/// Цайвар, бараан горимын алинд нь ч уншигдах өнгө болгоно: хар, цагаан, саарал бол үндсэн
/// өнгө (null), харин хэт бараан эсвэл хэт цайвар өнгийг бага зэрэг тайруулна.
String? _textColor(String? hex) {
  final rgb = _rgb(hex);
  if (rgb == null) return null;
  final channels = [rgb >> 16, (rgb >> 8) & 0xFF, rgb & 0xFF];
  double linear(int value) {
    final c = value / 255;
    return c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  double luminance() =>
      0.2126 * linear(channels[0]) + 0.7152 * linear(channels[1]) + 0.0722 * linear(channels[2]);

  final isGray = channels.reduce(math.max) - channels.reduce(math.min) < 40;
  if (isGray && (luminance() < 0.15 || luminance() > 0.45)) return null;
  for (var i = 0; i < 40 && luminance() < 0.15; i++) {
    for (var c = 0; c < 3; c++) {
      channels[c] += ((255 - channels[c]) * 0.06).ceil();
    }
  }
  for (var i = 0; i < 40 && luminance() > 0.45; i++) {
    for (var c = 0; c < 3; c++) {
      channels[c] = (channels[c] * 0.94).floor();
    }
  }
  return '#${_hex(channels[0] << 16 | channels[1] << 8 | channels[2])}';
}

/// Редакторын тодруулагч 40% тунгалаг. Цагаан цаасан дээрх өнгийг тунгалаг руу буцааж бодно.
String? _highlight(String? hex) {
  final rgb = _rgb(hex);
  if (rgb == null || rgb == 0xFFFFFF) return null;
  int channel(int shift) => (255 - (255 - ((rgb >> shift) & 0xFF)) / 0.4).round().clamp(0, 255);
  return '#66${_hex(channel(16) << 16 | channel(8) << 8 | channel(0))}';
}

String _number(double value) =>
    value == value.roundToDouble() ? '${value.round()}' : value.toString();

// ---------------------------------------------------------------------------
// Хадгалах
// ---------------------------------------------------------------------------

/// [ops] нь редакторын `document.toDelta().toJson()`.
Uint8List exportDocx({required String title, required List<dynamic> ops}) {
  final body = StringBuffer();
  if (title.isNotEmpty) {
    body.write('<w:p><w:pPr><w:pStyle w:val="Title"/></w:pPr>${_run(title, const {})}</w:p>');
  }
  final numbers = StringBuffer();
  var lastNumber = 1; // 1 = цэгтэй жагсаалт, 2-оос дээш = дугаартай жагсаалт бүр
  var inOrdered = false;
  var runs = StringBuffer();

  void endParagraph(Map<dynamic, dynamic> attributes) {
    final list = attributes['list'];
    final indent = (attributes['indent'] as num? ?? 0).toInt();
    final header = (attributes['header'] as num?)?.toInt();
    final properties = StringBuffer();
    // Элементүүдийн дараалал стандартад тогтсон: pStyle, numPr, ind, jc
    if (header != null) {
      properties.write('<w:pStyle w:val="Heading${header.clamp(1, 3)}"/>');
    } else if (attributes['blockquote'] == true) {
      properties.write('<w:pStyle w:val="Quote"/>');
    }
    if (list == 'ordered' && !inOrdered) {
      lastNumber++;
      numbers.write(
        '<w:num w:numId="$lastNumber"><w:abstractNumId w:val="1"/>'
        '<w:lvlOverride w:ilvl="0"><w:startOverride w:val="1"/></w:lvlOverride></w:num>',
      );
    }
    // Догол орсон дэд жагсаалт гол жагсаалтын дугаарыг таслахгүй.
    inOrdered = list == 'ordered' || (inOrdered && list != null && indent > 0);
    if (list != null) {
      final id = list == 'ordered' ? lastNumber : 1;
      properties.write(
        '<w:numPr><w:ilvl w:val="${indent.clamp(0, 8)}"/><w:numId w:val="$id"/></w:numPr>',
      );
    } else if (indent > 0) {
      properties.write('<w:ind w:left="${indent * 720}"/>');
    }
    final align = switch (attributes['align']) {
      'center' => 'center',
      'right' => 'right',
      'justify' => 'both',
      _ => null,
    };
    if (align != null) properties.write('<w:jc w:val="$align"/>');
    body.write('<w:p>');
    if (properties.isNotEmpty) body.write('<w:pPr>$properties</w:pPr>');
    body.write('$runs</w:p>');
    runs = StringBuffer();
  }

  for (final op in ops.cast<Map<dynamic, dynamic>>()) {
    final insert = op['insert'];
    if (insert is! String) continue;
    final attributes = op['attributes'] as Map<dynamic, dynamic>? ?? const {};
    final lines = insert.split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].isNotEmpty) runs.write(_run(lines[i], attributes));
      if (i < lines.length - 1) endParagraph(attributes);
    }
  }
  if (runs.isNotEmpty) endParagraph(const {});

  final archive = Archive();
  void add(String path, String xml) =>
      archive.add(ArchiveFile.bytes(path, utf8.encode('$_xmlHeader$xml')));
  add('[Content_Types].xml', _contentTypes);
  add('_rels/.rels', _packageRels);
  add('word/_rels/document.xml.rels', _documentRels);
  add('word/styles.xml', _stylesXml);
  add('word/fontTable.xml', _fontTableXml);
  add('word/numbering.xml', _numberingXml(numbers.toString()));
  add(
    'word/document.xml',
    '<w:document $_w><w:body>$body<w:sectPr><w:pgSz w:w="11906" w:h="16838"/>'
        '<w:pgMar w:top="1440" w:right="1440" w:bottom="1440" w:left="1440" '
        'w:header="708" w:footer="708" w:gutter="0"/></w:sectPr></w:body></w:document>',
  );
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

String _escape(String text) => text
    // XML-д зөвшөөрөгдөхгүй удирдах тэмдэгтүүд
    .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\uFFFE\uFFFF]'), '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

String _run(String text, Map<dynamic, dynamic> attributes) {
  // Элементүүдийн дараалал стандартад тогтсон.
  final properties = StringBuffer();
  final font = attributes['font'];
  if (font is String) properties.write(_fontXml(font));
  if (attributes['bold'] == true) properties.write('<w:b/>');
  if (attributes['italic'] == true) properties.write('<w:i/>');
  if (attributes['strike'] == true) properties.write('<w:strike/>');
  final color = _rgbOf(attributes['color']);
  if (color != null) properties.write('<w:color w:val="${_hex(color.rgb)}"/>');
  final size = double.tryParse('${attributes['size']}');
  if (size != null) {
    final half = (size * 2).round();
    properties.write('<w:sz w:val="$half"/><w:szCs w:val="$half"/>');
  }
  if (attributes['underline'] == true) properties.write('<w:u w:val="single"/>');
  final background = _rgbOf(attributes['background']);
  if (background != null) {
    int blend(int shift) =>
        (255 - (255 - ((background.rgb >> shift) & 0xFF)) * background.alpha).round();
    final fill = _hex(blend(16) << 16 | blend(8) << 8 | blend(0));
    properties.write('<w:shd w:val="clear" w:color="auto" w:fill="$fill"/>');
  }
  final script = switch (attributes['script']) {
    'super' => 'superscript',
    'sub' => 'subscript',
    _ => null,
  };
  if (script != null) properties.write('<w:vertAlign w:val="$script"/>');

  final content = text
      .split('\t')
      .map((part) => part.isEmpty ? '' : '<w:t xml:space="preserve">${_escape(part)}</w:t>')
      .join('<w:tab/>');
  return '<w:r>${properties.isEmpty ? '' : '<w:rPr>$properties</w:rPr>'}$content</w:r>';
}

({int rgb, double alpha})? _rgbOf(Object? value) {
  if (value is! String) return null;
  final hex = value.replaceFirst('#', '');
  final number = int.tryParse(hex, radix: 16);
  if (number == null) return null;
  if (hex.length == 6) return (rgb: number, alpha: 1);
  if (hex.length == 8) return (rgb: number & 0xFFFFFF, alpha: (number >> 24) / 255);
  return null;
}

String _fontXml(String font) {
  final name = _escape(_wordFonts[font] ?? font);
  return '<w:rFonts w:ascii="$name" w:hAnsi="$name" w:cs="$name"/>';
}

const _xmlHeader = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n';
const _w = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"';
const _officeRel = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
const _wordType = 'application/vnd.openxmlformats-officedocument.wordprocessingml';

const _contentTypes =
    '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
    '<Default Extension="rels" '
    'ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
    '<Default Extension="xml" ContentType="application/xml"/>'
    '<Override PartName="/word/document.xml" ContentType="$_wordType.document.main+xml"/>'
    '<Override PartName="/word/styles.xml" ContentType="$_wordType.styles+xml"/>'
    '<Override PartName="/word/fontTable.xml" ContentType="$_wordType.fontTable+xml"/>'
    '<Override PartName="/word/numbering.xml" ContentType="$_wordType.numbering+xml"/>'
    '</Types>';

const _relationships = 'http://schemas.openxmlformats.org/package/2006/relationships';

const _packageRels =
    '<Relationships xmlns="$_relationships">'
    '<Relationship Id="rId1" Type="$_officeRel/officeDocument" Target="word/document.xml"/>'
    '</Relationships>';

const _documentRels =
    '<Relationships xmlns="$_relationships">'
    '<Relationship Id="rId1" Type="$_officeRel/styles" Target="styles.xml"/>'
    '<Relationship Id="rId2" Type="$_officeRel/numbering" Target="numbering.xml"/>'
    '<Relationship Id="rId3" Type="$_officeRel/fontTable" Target="fontTable.xml"/>'
    '</Relationships>';

String _heading(int level) =>
    '<w:style w:type="paragraph" w:styleId="Heading$level"><w:name w:val="heading $level"/>'
    '<w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:qFormat/>'
    '<w:pPr><w:keepNext/><w:spacing w:before="240" w:after="120"/>'
    '<w:outlineLvl w:val="${level - 1}"/></w:pPr>'
    '<w:rPr><w:b/><w:sz w:val="${(_headingSizes[level]! * 2).round()}"/></w:rPr></w:style>';

final _stylesXml =
    '<w:styles $_w><w:docDefaults><w:rPrDefault><w:rPr>${_fontXml('Lora')}'
    '<w:sz w:val="${(_bodySize * 2).round()}"/><w:szCs w:val="${(_bodySize * 2).round()}"/>'
    '<w:lang w:val="mn-MN"/></w:rPr></w:rPrDefault>'
    '<w:pPrDefault><w:pPr><w:spacing w:after="120" w:line="324" w:lineRule="auto"/></w:pPr>'
    '</w:pPrDefault></w:docDefaults>'
    '<w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/>'
    '<w:qFormat/></w:style>'
    '<w:style w:type="paragraph" w:styleId="Title"><w:name w:val="Title"/>'
    '<w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:qFormat/>'
    '<w:pPr><w:spacing w:after="240"/></w:pPr>'
    '<w:rPr><w:b/><w:sz w:val="56"/></w:rPr></w:style>'
    '${_heading(1)}${_heading(2)}${_heading(3)}'
    '<w:style w:type="paragraph" w:styleId="Quote"><w:name w:val="Quote"/>'
    '<w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:qFormat/>'
    '<w:pPr><w:pBdr><w:left w:val="single" w:sz="18" w:space="10" w:color="1E3A7B"/></w:pBdr>'
    '<w:ind w:left="360"/></w:pPr><w:rPr><w:i/></w:rPr></w:style>'
    '</w:styles>';

/// Фонт суугаагүй компьютер дээр Word эдгээр фонтоор орлуулна.
final _fontTableXml =
    '<w:fonts $_w>'
    '${[('Lora', 'Cambria'), ('PT Serif', 'Cambria'), ('Playfair Display', 'Georgia'), ('Comfortaa', 'Calibri'), ('Caveat', 'Segoe Script'), ('PT Mono', 'Courier New')].map((font) => '<w:font w:name="${font.$1}"><w:altName w:val="${font.$2}"/></w:font>').join()}'
    '</w:fonts>';

String _numberingXml(String numbers) {
  String levels(String Function(int) format, String Function(int) text) => [
    for (var i = 0; i < 9; i++)
      '<w:lvl w:ilvl="$i"><w:start w:val="1"/><w:numFmt w:val="${format(i)}"/>'
          '<w:lvlText w:val="${text(i)}"/><w:lvlJc w:val="left"/>'
          '<w:pPr><w:ind w:left="${720 * (i + 1)}" w:hanging="360"/></w:pPr></w:lvl>',
  ].join();
  final ordered = ['decimal', 'lowerLetter', 'lowerRoman'];
  return '<w:numbering $_w>'
      '<w:abstractNum w:abstractNumId="0"><w:multiLevelType w:val="hybridMultilevel"/>'
      '${levels((_) => 'bullet', (_) => '•')}</w:abstractNum>'
      '<w:abstractNum w:abstractNumId="1"><w:multiLevelType w:val="hybridMultilevel"/>'
      '${levels((i) => ordered[i % 3], (i) => '%${i + 1}.')}</w:abstractNum>'
      '<w:num w:numId="1"><w:abstractNumId w:val="0"/></w:num>$numbers</w:numbering>';
}
