import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/app_localizations.dart';
import '../widgets/common_widgets.dart';

const _webAddress = 'https://rashaantinarvannaim9.github.io/flutter_ehlel/';

Uri storyLink(String id) =>
    (kIsWeb ? Uri.base.resolve('.') : Uri.parse(_webAddress)).replace(queryParameters: {'s': id});

/// Апп зохиолын холбоосоор нээгдсэн бол тэр зохиолын дугаар
String? get openedStoryId {
  final id = Uri.base.queryParameters['s'];
  return id == null || !RegExp(r'^[\w-]{1,64}$').hasMatch(id) ? null : id;
}

/// Утсан дээр Messenger зэрэг сонгох цонх, компьютер дээр холбоосыг хуулна.
Future<void> shareStory(BuildContext context, {required String id, required String title}) async {
  final link = storyLink(id);
  final phone =
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.android;
  if (phone) {
    try {
      await SharePlus.instance.share(
        ShareParams(uri: link, title: title, mailToFallbackEnabled: false),
      );
      return;
    } catch (error) {
      debugPrint('Хуваалцах цонх нээгдсэнгүй: $error');
    }
  }
  await Clipboard.setData(ClipboardData(text: '$link'));
  if (context.mounted) showMessage(context, context.tr('link_copied'));
}
