import 'package:flutter/material.dart';

import 'saved_tab.dart';

/// The app currently has a single screen: saved bios and copy history.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FF Bio Studio', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: Colors.transparent,
      ),
      body: const SavedTab(),
    );
  }
}
