import 'package:flutter/material.dart';

import '../data/models.dart';
import 'app_scope.dart';
import 'bio_card.dart';

/// Favourites and history. Both come from local storage, so this tab works offline.
class SavedTab extends StatelessWidget {
  const SavedTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).store;
    return DefaultTabController(
      length: 2,
      child: Column(children: [
        const TabBar(tabs: [Tab(text: 'Favourites'), Tab(text: 'History')]),
        Expanded(
          child: ListenableBuilder(
            listenable: store,
            builder: (context, _) => TabBarView(children: [
              _list(context, store.favorites, 'No favourites yet. Tap the heart on any bio.'),
              _list(context, store.history, 'Nothing copied yet.', onClear: store.history.isEmpty ? null : store.clearHistory),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _list(BuildContext context, List<Bio> items, String empty, {VoidCallback? onClear}) {
    if (items.isEmpty) {
      return Center(
        child: Padding(padding: const EdgeInsets.all(24), child: Text(empty, textAlign: TextAlign.center)),
      );
    }
    // Same responsive grid as the Bio Codes tab: one column on phones, more on wide screens.
    return Column(children: [
      if (onClear != null)
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
              onPressed: onClear,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Clear history'),
            ),
          ),
        ),
      Expanded(
        child: GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 480,
            mainAxisExtent: BioCard.heightOf(context),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: items.length,
          itemBuilder: (_, i) => BioCard(key: ValueKey(items[i].code), bio: items[i]),
        ),
      ),
    ]);
  }
}
