import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/bio_api.dart';
import '../data/models.dart';
import 'bio_card.dart';

/// Searches the bios loaded from the API.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();
  List<Bio> _results = const [];
  List<Bio> _api = const [];
  bool _loading = true, _failed = false;
  Timer? _debounce;
  int _searchId = 0;

  @override
  void initState() {
    super.initState();
    // Whole library (all.json) is loaded once so search matches real bios.
    BioApi.all().then((list) {
      if (!mounted) return;
      _api = list;
      setState(() => _loading = false);
      if (_controller.text.trim().isNotEmpty) _search(_controller.text);
    }).catchError((_) {
      if (mounted) setState(() {
        _loading = false;
        _failed = true;
      });
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchId++;
    _controller.dispose();
    super.dispose();
  }

  /// Waits until typing pauses, so every key press stays instant.
  void _onChanged(String v) {
    _debounce?.cancel();
    if (v.trim().isEmpty) {
      _searchId++;
      setState(() => _results = const []);
      return;
    }
    setState(() {}); // updates only the clear button; cards keep their state
    _debounce = Timer(const Duration(milliseconds: 220), () => _search(v));
  }

  /// Scans the library in small chunks, yielding to the browser between them.
  /// A newer search cancels an older one.
  Future<void> _search(String v) async {
    final id = ++_searchId;
    final q = v.trim().toLowerCase();
    if (q.isEmpty) {
      setState(() => _results = const []);
      return;
    }
    final found = <Bio>[];
    final list = _api;
    for (var i = 0; i < list.length && found.length < 60; i++) {
      if (list[i].searchKey.contains(q)) found.add(list[i]);
      if (i % 4000 == 3999) {
        await Future<void>.delayed(Duration.zero);
        if (id != _searchId || !mounted) return;
      }
    }
    if (id != _searchId || !mounted) return;
    setState(() => _results = found);
  }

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
            hintText: 'Search bios',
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
                  _failed
                      ? 'Could not load bios. Check your internet.'
                      : _loading
                      ? 'Loading bios...'
                      : empty
                      ? 'Type a word to search the bios.'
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
                key: ObjectKey(_results[i]),
                bio: _results[i],
                onEdit: (b) => Navigator.of(context).pop(b),
              ),
            ),
    );
  }
}
