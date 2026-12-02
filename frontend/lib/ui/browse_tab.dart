import 'package:flutter/material.dart';

import '../state/browse_controller.dart';
import 'app_scope.dart';
import 'bio_card.dart';

class BrowseTab extends StatefulWidget {
  const BrowseTab({super.key});
  @override
  State<BrowseTab> createState() => _BrowseTabState();
}

class _BrowseTabState extends State<BrowseTab> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  late BrowseController _c;
  bool _bound = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_bound) {
      _c = AppScope.of(context).browse;
      _scroll.addListener(_onScroll);
      _bound = true;
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_c.error != null) return; // errors are retried only via the Retry button
    if (_scroll.hasClients && _scroll.position.extentAfter < 900) _c.loadMore();
  }

  /// If the first page does not fill the screen (tall or landscape layouts) no
  /// scroll event fires, so keep loading until it is filled.
  void _fillViewport() {
    if (!mounted || !_scroll.hasClients || _c.error != null) return;
    if (_scroll.position.extentAfter < 900) _c.loadMore();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final items = _c.items;
        if (items.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _fillViewport());
        return RefreshIndicator(
          onRefresh: _c.refresh,
          child: CustomScrollView(
            controller: _scroll,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _header()),
              SliverToBoxAdapter(child: _searchField()),
              SliverToBoxAdapter(child: _chips()),
              if (items.isEmpty)
                SliverFillRemaining(hasScrollBody: false, child: _emptyState())
              else ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 480,
                      mainAxisExtent: BioCard.heightOf(context),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, i) => BioCard(key: ValueKey(items[i].id), bio: items[i]),
                      childCount: items.length,
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: _footer()),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _header() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Ready-made Bio Codes', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text('Tap Copy, then paste the code into your Free Fire bio.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ]),
      );

  Widget _searchField() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: TextField(
          controller: _search,
          onChanged: _c.setQuery,
          textInputAction: TextInputAction.search,
          autocorrect: false,
          decoration: InputDecoration(
            hintText: 'Search bios (king, love, squad…)',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _search,
              builder: (_, v, __) => v.text.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      tooltip: 'Clear',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _search.clear();
                        _c.setQuery('');
                      },
                    ),
            ),
            filled: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          ),
        ),
      );

  Widget _chips() {
    final cats = _c.meta?.categories ?? const [];
    if (cats.isEmpty) return const SizedBox(height: 8);
    return SizedBox(
      height: 56,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text('All${_c.meta == null ? '' : ' · ${_fmt(_c.meta!.total)}'}'),
              selected: _c.category == null,
              onSelected: (_) => _c.setCategory(null),
            ),
          ),
          for (final cat in cats)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text('${cat.name} · ${_fmt(cat.count)}'),
                selected: _c.category == cat.slug,
                onSelected: (_) => _c.setCategory(cat.slug),
              ),
            ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    if (_c.loading) return const Center(child: CircularProgressIndicator());
    if (_c.error != null) return _message(_c.error!, retry: true);
    return _message('No bios found. Try a different word or category.');
  }

  Widget _footer() {
    Widget child;
    if (_c.loading) {
      child = const SizedBox(height: 28, width: 28, child: CircularProgressIndicator(strokeWidth: 3));
    } else if (_c.error != null) {
      child = _message(_c.error!, retry: true, loadMore: true);
    } else if (_c.capped && _c.hasMore) {
      child = Text('Showing the first ${_fmt(BrowseController.maxItems)} results. Refine your search to see others.',
          textAlign: TextAlign.center);
    } else if (!_c.hasMore) {
      child = const Text('You reached the end.');
    } else {
      child = const SizedBox.shrink();
    }
    return Padding(padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16), child: Center(child: child));
  }

  Widget _message(String text, {bool retry = false, bool loadMore = false}) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(text, textAlign: TextAlign.center),
            if (retry) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                onPressed: loadMore ? _c.loadMore : _c.refresh,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ]),
        ),
      );

  static String _fmt(int n) {
    final s = n.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }
}
