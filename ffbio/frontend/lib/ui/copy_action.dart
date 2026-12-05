import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/models.dart';
import 'app_scope.dart';

/// One-tap copy: puts the bio code on the clipboard and records it in history.
Future<void> copyBio(BuildContext context, Bio bio) async {
  final store = AppScope.of(context).store;
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  try {
    await Clipboard.setData(ClipboardData(text: bio.code));
    await store.addHistory(bio);
    messenger.showSnackBar(const SnackBar(content: Text('Copied! Paste it in your Free Fire bio.'), duration: Duration(seconds: 2)));
  } catch (_) {
    messenger.showSnackBar(const SnackBar(
        content: Text('Copy was blocked by the browser. Open the site over HTTPS and try again.')));
  }
}
