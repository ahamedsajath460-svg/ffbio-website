import 'package:flutter/material.dart';

import 'saved_tab.dart';

/// Full-screen Saved page (favourites + history). Tapping the pencil on a card
/// returns that bio so the home screen can open it in the editor.
class SavedPage extends StatelessWidget {
  const SavedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved', style: TextStyle(fontWeight: FontWeight.w800))),
      body: SavedTab(onEdit: (b) => Navigator.of(context).pop(b)),
    );
  }
}
