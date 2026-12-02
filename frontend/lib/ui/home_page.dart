import 'package:flutter/material.dart';

import 'browse_tab.dart';
import 'saved_tab.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  static const _destinations = [
    (Icons.grid_view_rounded, 'Bio Codes'),
    (Icons.favorite_rounded, 'Saved'),
  ];

  @override
  Widget build(BuildContext context) {
    // IndexedStack keeps each tab's state (scroll position, inputs) alive.
    final body = IndexedStack(index: _index, children: const [BrowseTab(), SavedTab()]);
    // Mobile first: bottom navigation by default, a side rail on wide screens.
    final wide = MediaQuery.sizeOf(context).width >= 800;
    return Scaffold(
      appBar: AppBar(
        title: const Text('FF Bio Studio', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: Colors.transparent,
      ),
      body: wide
          ? Row(children: [
              NavigationRail(
                selectedIndex: _index,
                onDestinationSelected: (i) => setState(() => _index = i),
                labelType: NavigationRailLabelType.all,
                destinations: [
                  for (final d in _destinations) NavigationRailDestination(icon: Icon(d.$1), label: Text(d.$2)),
                ],
              ),
              Expanded(child: body),
            ])
          : body,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: [for (final d in _destinations) NavigationDestination(icon: Icon(d.$1), label: d.$2)],
            ),
    );
  }
}
