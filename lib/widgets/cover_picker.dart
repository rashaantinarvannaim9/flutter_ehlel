import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/app_localizations.dart';
import '../models/classic_stories.dart';
import 'book_cover.dart';
import 'common_widgets.dart';

/// Хэрэглэгчийн сонголт: өөрийн зураг, эсвэл [cover] (бэлэн зураг, null бол төрлийн зураг)
typedef CoverChoice = ({Uint8List? photo, String? cover});

Future<CoverChoice?> pickCover(
  BuildContext context, {
  required String title,
  required String genre,
  required bool canUpload,
}) => showModalBottomSheet<CoverChoice>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _CoverPicker(title: title, genre: genre, canUpload: canUpload),
);

class _CoverPicker extends StatelessWidget {
  const _CoverPicker({required this.title, required this.genre, required this.canUpload});

  /// covers bucket-ийн хязгаар
  static const _maxBytes = 2097152;

  final String title;
  final String genre;
  final bool canUpload;

  Future<void> _upload(BuildContext context) async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      // Нээгдэхгүй файлыг (жишээ нь HEIC) энд барина.
      final codec = await ui.instantiateImageCodec(bytes);
      codec.dispose();
      if (!context.mounted) return;
      if (bytes.length > _maxBytes) {
        showMessage(context, context.tr('photo_too_big'));
        return;
      }
      Navigator.pop(context, (photo: bytes, cover: null));
    } catch (_) {
      if (context.mounted) showMessage(context, context.tr('photo_failed'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final covers = [null, for (final story in classicStories) '$artPrefix${story.item.id}'];
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: Text(
              context.tr('cover_title'),
              style: const TextStyle(fontFamily: 'Lora', fontSize: 20, fontWeight: FontWeight.w600),
            ),
          ),
          if (canUpload)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: OutlinedButton.icon(
                onPressed: () => _upload(context),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                icon: const Icon(Icons.add_photo_alternate_outlined, size: 20),
                label: Text(context.tr('cover_upload')),
              ),
            ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 130,
                mainAxisSpacing: 16,
                crossAxisSpacing: 14,
                childAspectRatio: 2 / 3,
              ),
              itemCount: covers.length,
              itemBuilder: (context, index) => Semantics(
                button: true,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context, (photo: null, cover: covers[index])),
                  child: BookCover(title: title, genre: genre, cover: covers[index] ?? ''),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
