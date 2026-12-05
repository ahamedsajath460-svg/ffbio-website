import 'package:flutter/material.dart';

import 'editor_panel.dart';

/// Full-screen Bio Code Editor page.
class EditorPage extends StatelessWidget {
  const EditorPage({super.key, this.initialText = 'FF BIO'});
  final String initialText;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bio Code Editor', style: TextStyle(fontWeight: FontWeight.w800))),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.only(top: 12, bottom: 24),
          child: EditorPanel(initialText: initialText),
        ),
      ),
    );
  }
}
