import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../screens/story_editor_screen.dart';
import '../state/story_store.dart';
import '../widgets/common_widgets.dart';
import 'docx.dart';

const _maxFileBytes = 20 * 1024 * 1024;

const _wordFiles = XTypeGroup(
  label: 'Word',
  extensions: ['docx'],
  mimeTypes: [docxMimeType],
  uniformTypeIdentifiers: ['org.openxmlformats.wordprocessingml.document'],
);

/// Word файлыг шинэ ноорог болгож нээнэ. Байгаа түүхүүдийг өөрчлөхгүй.
Future<void> openWordFile(BuildContext context) async {
  final store = context.read<StoryStore>();
  final UserStory story;
  final bool skipped;
  try {
    final file = await openFile(acceptedTypeGroups: const [_wordFiles]);
    if (file == null) return;
    if (await file.length() > _maxFileBytes) throw const FormatException('file too large');
    final document = importDocx(await file.readAsBytes());
    final name = file.name.replaceFirst(RegExp(r'\.docx$', caseSensitive: false), '');
    story = UserStory(
      id: newStoryId(),
      title: String.fromCharCodes((document.title ?? name).runes.take(UserStory.maxTitleLength)),
      body: document.body,
      delta: document.delta,
      genre: 'Fantasy',
      updatedAt: DateTime.now(),
    );
    skipped = document.skippedContent;
  } catch (error) {
    debugPrint('Word файл нээж чадсангүй: $error');
    if (context.mounted) showMessage(context, context.tr('docx_open_failed'));
    return;
  }
  try {
    await store.saveStory(story);
  } catch (_) {
    // Санах ой дүүрэн үед устгалтыг бичих нь ч алдаа өгч магадгүй.
    await store.deleteStory(story.id).catchError((Object _) {});
    if (context.mounted) showMessage(context, context.tr('story_too_big'));
    return;
  }
  if (!context.mounted) return;
  openEditor(context, story);
  if (skipped) showMessage(context, context.tr('docx_skipped'));
}

/// Түүхийг Word файл болгож татна.
Future<void> saveWordFile(
  BuildContext context, {
  required String title,
  required List<dynamic> ops,
}) async {
  try {
    final bytes = exportDocx(title: title, ops: ops);
    var name = title.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), ' ').trim();
    if (name.length > 80) name = name.substring(0, 80).trim();
    if (name.isEmpty) name = context.tr('untitled');
    await _write('$name.docx', bytes);
    if (context.mounted) showMessage(context, context.tr('docx_saved'));
  } on _Cancelled {
    return;
  } catch (error) {
    debugPrint('Word файл хадгалж чадсангүй: $error');
    if (context.mounted) showMessage(context, context.tr('docx_save_failed'));
  }
}

class _Cancelled implements Exception {}

Future<void> _write(String name, Uint8List bytes) async {
  // Вэб дээр browser өөрөө Downloads хавтас руу татна.
  var path = name;
  if (!kIsWeb) {
    final location = await getSaveLocation(
      suggestedName: name,
      acceptedTypeGroups: const [_wordFiles],
    );
    if (location == null) throw _Cancelled();
    path = location.path;
  }
  await XFile.fromData(bytes, name: name, mimeType: docxMimeType).saveTo(path);
}
