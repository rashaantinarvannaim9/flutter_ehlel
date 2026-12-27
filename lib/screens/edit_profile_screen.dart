import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../services/cloud.dart' show UsernameTaken;
import '../state/story_store.dart';
import '../widgets/book_cover.dart';
import '../widgets/common_widgets.dart';

void openEditProfile(BuildContext context) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const EditProfileScreen()));
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  /// Browser-ийн санах ой жижиг тул хэт том зургийг хадгалахгүй.
  static const _maxPhotoBytes = 1500000;

  late final StoryStore _store = context.read<StoryStore>();
  final _formKey = GlobalKey<FormState>();
  late final _nickname = TextEditingController(text: _store.userName);
  late final _username = TextEditingController(text: _store.username);
  late final _bio = TextEditingController(text: _store.bio);
  late final _book = TextEditingController(text: _store.favoriteBook);
  late Uint8List? _photo = _store.photo;
  bool _busy = false;

  @override
  void dispose() {
    _nickname.dispose();
    _username.dispose();
    _bio.dispose();
    _book.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      // Нээгдэхгүй файлыг (жишээ нь HEIC) энд барина.
      final codec = await ui.instantiateImageCodec(bytes);
      codec.dispose();
      if (!mounted) return;
      if (bytes.length > _maxPhotoBytes) {
        showMessage(context, context.tr('photo_too_big'));
        return;
      }
      setState(() => _photo = bytes);
    } catch (_) {
      if (mounted) showMessage(context, context.tr('photo_failed'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await _store.saveProfile(
        name: _nickname.text.trim(),
        username: _username.text.trim(),
        bio: _bio.text.trim(),
        favoriteBook: _book.text.trim(),
        photo: _photo,
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      showMessage(
        context,
        context.tr(error is UsernameTaken ? 'username_taken' : 'profile_save_failed'),
      );
    }
  }

  Widget _field(String label, Widget field) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.tr(label), style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        field,
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('edit_profile')),
        actions: [
          TextButton(onPressed: _busy ? null : _save, child: Text(context.tr('save'))),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Semantics(
                  button: true,
                  label: context.tr('change_photo'),
                  child: GestureDetector(
                    onTap: _pickPhoto,
                    child: Stack(
                      children: [
                        ProfileAvatar(name: _nickname.text, photo: _photo, radius: 56),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: colors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.photo_camera_outlined,
                              size: 20,
                              color: colors.onPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  TextButton(onPressed: _pickPhoto, child: Text(context.tr('change_photo'))),
                  if (_photo != null)
                    TextButton(
                      onPressed: () => setState(() => _photo = null),
                      child: Text(context.tr('remove_photo')),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              _field(
                'nickname',
                TextFormField(
                  controller: _nickname,
                  maxLength: 30,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: context.tr('nickname_hint'),
                    counterText: '',
                  ),
                  validator: (value) =>
                      value!.trim().isEmpty ? context.tr('nickname_required') : null,
                ),
              ),
              _field(
                'username',
                TextFormField(
                  controller: _username,
                  maxLength: 20,
                  autocorrect: false,
                  inputFormatters: [
                    TextInputFormatter.withFunction(
                      (_, value) => value.copyWith(text: value.text.toLowerCase()),
                    ),
                  ],
                  decoration: const InputDecoration(
                    hintText: 'dreamer_01',
                    prefixText: '@',
                    counterText: '',
                    errorMaxLines: 2,
                  ),
                  validator: (value) {
                    final text = value!.trim();
                    return text.isEmpty || RegExp(r'^[a-z0-9_.]{3,20}$').hasMatch(text)
                        ? null
                        : context.tr('username_invalid');
                  },
                ),
              ),
              _field(
                'bio',
                TextFormField(
                  controller: _bio,
                  maxLength: 120,
                  minLines: 2,
                  maxLines: 4,
                  decoration: InputDecoration(hintText: context.tr('bio_hint')),
                ),
              ),
              _field(
                'favorite_book',
                TextFormField(
                  controller: _book,
                  maxLength: 80,
                  decoration: InputDecoration(
                    hintText: context.tr('favorite_book_hint'),
                    counterText: '',
                  ),
                ),
              ),
              const SizedBox(height: 4),
              FilledButton(onPressed: _busy ? null : _save, child: Text(context.tr('save'))),
            ],
          ),
        ),
      ),
    );
  }
}
