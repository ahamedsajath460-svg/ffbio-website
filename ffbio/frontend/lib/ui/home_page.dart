import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/bio_library.dart';
import '../core/theme.dart';
import '../data/bio_api.dart';
import '../data/models.dart';
import 'bio_card.dart';
import 'editor_page.dart';
import 'info_sections.dart';
import 'menu_pages.dart';
import 'saved_page.dart';
import 'search_page.dart';
import 'tab_strip.dart';

/// Single-page layout: header, hero, editor, pinned tabs, bio grid, info.
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _pageSize = 12;

  final _scroll = ScrollController();
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _data = <String, _TabData>{};

  int _tabIndex = 0;

  BioTab get _tab => bioTabs[_tabIndex];
  _TabData get _td => _data.putIfAbsent(_tab.id, _TabData.new);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Loads the next batch of bios for the current tab from the API.
  Future<void> _load() async {
    final tab = _tab;
    final d = _data.putIfAbsent(tab.id, _TabData.new);
    if (d.loading || d.done) return;
    setState(() {
      d.loading = true;
      d.failed = false;
    });
    var got = 0;
    try {
      // Premium / Coloured are filtered views, so keep fetching until a batch is full.
      for (var tries = 0; tries < 10 && got < _pageSize && !d.done; tries++) {
        final page = await BioApi.fetchPage(BioApi.sourceFor(tab), d.nextPage);
        d.nextPage++;
        final items = page.bios.where((b) => BioApi.accepts(tab, b)).toList();
        got += items.length;
        if (!page.hasMore) d.done = true;
        // Show bios as soon as each page arrives instead of waiting for all pages.
        if (items.isNotEmpty && mounted) setState(() => d.bios.addAll(items));
      }
    } catch (_) {
      d.failed = true;
    }
    if (!mounted) return;
    setState(() => d.loading = false);
    // Fetch the next page quietly now, so "Load More" is instant.
    if (!d.done && !d.failed) {
      BioApi.fetchPage(BioApi.sourceFor(tab), d.nextPage).then((_) {}, onError: (_) {});
    }
  }

  void _selectTab(int i) {
    if (i == _tabIndex) return;
    setState(() => _tabIndex = i);
    _load();
  }

  void _openEditor([String? text]) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => EditorPage(initialText: text == null ? 'FF BIO' : text.replaceAll('\n', ' ')),
    ));
  }

  Future<void> _openSaved() async {
    final bio = await Navigator.of(context).push<Bio>(MaterialPageRoute(builder: (_) => const SavedPage()));
    if (bio != null && mounted) _openEditor(bio.plain);
  }

  void _goHome() {
    if (_scroll.hasClients) {
      _scroll.animateTo(0, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
    }
  }

  Future<void> _openCategories() async {
    final i = await Navigator.of(context).push<int>(MaterialPageRoute(builder: (_) => CategoriesPage(current: _tabIndex)));
    if (i == null || !mounted) return;
    _selectTab(i);
    // Bring the bio grid into view: tabs are pinned just below the hero + search bar.
    if (_scroll.hasClients) {
      _scroll.animateTo(
        math.min(_scroll.position.maxScrollExtent, 420.0),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _openSearch() async {
    final bio = await Navigator.of(context).push<Bio>(MaterialPageRoute(builder: (_) => const SearchPage()));
    if (bio != null && mounted) _openEditor(bio.plain);
  }

  @override
  Widget build(BuildContext context) {
    final tab = _tab;
    final td = _td;
    return Scaffold(
      key: _scaffoldKey,
      endDrawer: MenuDrawer(
        onHome: _goHome,
        onEditor: () => _openEditor(),
        onSearch: _openSearch,
        onSaved: _openSaved,
        onCategories: _openCategories,
      ),
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          controller: _scroll,
          cacheExtent: 700,
          slivers: [
            SliverToBoxAdapter(child: _TopBar(onMenu: () => _scaffoldKey.currentState?.openEndDrawer())),
            SliverToBoxAdapter(child: RepaintBoundary(child: _Hero(onOpenEditor: () => _openEditor()))),
            SliverToBoxAdapter(child: _SearchBar(onTap: _openSearch)),
            SliverPersistentHeader(
              pinned: true,
              delegate: _TabsDelegate(index: _tabIndex, onSelect: _selectTab),
            ),
            SliverToBoxAdapter(child: _SectionTitle(title: tab.title, subtitle: tab.subtitle)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 260,
                  mainAxisExtent: BioCard.heightOf(context),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, i) => BioCard(
                    key: ValueKey('${tab.id}:$i'),
                    bio: td.bios[i],
                    onEdit: (b) => _openEditor(b.plain),
                  ),
                  childCount: td.bios.length,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: td.loading
                    ? const Center(
                        child: SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(strokeWidth: 3, color: Brand.red),
                        ),
                      )
                    : td.failed
                    ? Center(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const Text('Could not load bios. Check your internet.',
                              style: TextStyle(color: Brand.muted, fontSize: 13)),
                          const SizedBox(height: 8),
                          OutlinedButton(onPressed: _load, child: const Text('Retry')),
                        ]),
                      )
                    : !td.done
                    ? Center(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [BoxShadow(color: Brand.red.withOpacity(0.45), blurRadius: 16)],
                          ),
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: Brand.red,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(130, 44),
                              shape: const StadiumBorder(),
                            ),
                            onPressed: _load,
                            child: const Row(mainAxisSize: MainAxisSize.min, children: [
                              Text('Load More', style: TextStyle(fontWeight: FontWeight.w700)),
                              SizedBox(width: 4),
                              Icon(Icons.expand_more_rounded, size: 20),
                            ]),
                          ),
                        ),
                      )
                    : Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                              td.bios.isEmpty
                                  ? 'No bios yet. Use the editor to make your own.'
                                  : 'That is all for this tab. Try another tab or use search.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Brand.muted, fontSize: 13)),
                        ),
                      ),
              ),
            ),
            const SliverToBoxAdapter(child: InfoSections()),
          ],
        ),
      ),
    );
  }
}

/// Bios loaded so far for one tab.
class _TabData {
  final List<Bio> bios = [];
  int nextPage = 1;
  bool loading = false, done = false, failed = false;
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onMenu});
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Brand.border))),
      child: Row(children: [
        ClipOval(
          child: Image.asset('assets/logo.png', width: 40, height: 40, cacheWidth: 120, fit: BoxFit.cover),
        ),
        const SizedBox(width: 10),
        const Text('FF BIO CODE', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 0.6)),
        const Spacer(),
        IconButton(
          tooltip: 'Menu',
          icon: const Icon(Icons.menu_rounded),
          onPressed: onMenu,
        ),
      ]),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onOpenEditor});
  final VoidCallback onOpenEditor;

  Widget _pill(String s) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Brand.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Brand.border),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.circle, size: 8, color: Brand.redBright),
          const SizedBox(width: 6),
          Text(s, style: const TextStyle(fontSize: 12, color: Brand.muted)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -1.1),
          radius: 1.1,
          colors: [Color(0x40E11D2E), Color(0x00070708)],
        ),
      ),
      child: Column(children: [
        const Text(
          'FREE FIRE BIO CODE | FF BIO CODE',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, height: 1.12, letterSpacing: 0.4),
        ),
        const SizedBox(height: 12),
        const Text(
          'Find the best Free Fire bio codes. Copy a colourful, stylish bio and make your profile look like a pro.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Brand.muted, fontSize: 14, height: 1.45),
        ),
        const SizedBox(height: 18),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Brand.red,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 46),
            padding: const EdgeInsets.symmetric(horizontal: 22),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: onOpenEditor,
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Text('OPEN BIO CODE EDITOR', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.4)),
            SizedBox(width: 8),
            Icon(Icons.arrow_forward_rounded, size: 18),
          ]),
        ),
        const SizedBox(height: 16),
        Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
          _pill('Premium Codes'),
          _pill('Trending 2026'),
        ]),
      ]),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Material(
        color: Brand.surface2,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Brand.border),
            ),
            child: const Row(children: [
              Icon(Icons.search_rounded, size: 22, color: Brand.redBright),
              SizedBox(width: 10),
              Expanded(
                child: Text('Search bios',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Brand.muted, fontSize: 14)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});
  final String title, subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 16),
      child: Column(children: [
        Text(title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, height: 1.15)),
        const SizedBox(height: 10),
        Container(
          width: 56,
          height: 3,
          decoration: BoxDecoration(
            color: Brand.red,
            borderRadius: BorderRadius.circular(3),
            boxShadow: [BoxShadow(color: Brand.red.withOpacity(0.6), blurRadius: 8)],
          ),
        ),
        const SizedBox(height: 12),
        Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted, fontSize: 13.5)),
      ]),
    );
  }
}

class _TabsDelegate extends SliverPersistentHeaderDelegate {
  _TabsDelegate({required this.index, required this.onSelect});
  final int index;
  final ValueChanged<int> onSelect;

  @override
  double get minExtent => 56;
  @override
  double get maxExtent => 56;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) =>
      RepaintBoundary(child: TabStrip(index: index, onSelect: onSelect));

  @override
  bool shouldRebuild(_TabsDelegate old) => old.index != index;
}
