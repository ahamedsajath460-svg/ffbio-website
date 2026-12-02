import 'package:flutter/material.dart';

import '../core/bio_library.dart';
import '../core/theme.dart';
import '../data/models.dart';
import 'bio_card.dart';

/// Search the library, or type your own name to get colour bios made from it.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();
  List<Bio> _results = const [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String v) => setState(() => _results = BioLibrary.search(v));

  @override
  Widget build(BuildContext context) {
    final empty = _controller.text.trim().isEmpty;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _controller,
          autofocus: true,
          maxLength: 40,
          textInputAction: TextInputAction.search,
          onChanged: _onChanged,
          decoration: const InputDecoration(
            hintText: 'Search bios or type your name',
            hintStyle: TextStyle(color: Brand.muted),
            border: InputBorder.none,
            counterText: '',
          ),
        ),
        actions: [
          if (!empty)
            IconButton(
              tooltip: 'Clear',
              icon: const Icon(Icons.close_rounded),
              onPressed: () {
                _controller.clear();
                _onChanged('');
              },
            ),
        ],
      ),
      body: _results.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Text(
                  empty
                      ? 'Try "Booyah", "King" or your own name.\nYour text turns into ready-to-copy colour bios.'
                      : 'No bios found. Try a shorter word.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Brand.muted, height: 1.5),
                ),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 260,
                mainAxisExtent: BioCard.heightOf(context),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: _results.length,
              itemBuilder: (_, i) => BioCard(
                key: ValueKey('${_controller.text}:$i'),
                bio: _results[i],
                onEdit: (b) => Navigator.of(context).pop(b),
              ),
            ),
    );
  }
}
