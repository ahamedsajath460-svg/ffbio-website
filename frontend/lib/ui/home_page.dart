import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/bio_library.dart';
import '../core/theme.dart';
import '../data/models.dart';
import 'bio_card.dart';
import 'editor_panel.dart';
import 'info_sections.dart';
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
  final _editorKey = GlobalKey();
  final _cache = <String, Bio>{};

  int _tabIndex = 0;
  int _count = _pageSize;
  bool _editorOpen = false;
  String _editorText = 'FF BIO';
  int _editorSeed = 0;

  BioTab get _tab => bioTabs[_tabIndex];

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Bio _bio(int i) => _cache.putIfAbsent('${_tab.id}:$i', () => BioLibrary.bioAt(_tab, i));

  void _selectTab(int i) {
    if (i == _tabIndex) return;
    setState(() {
      _tabIndex = i;
      _count = _pageSize;
    });
  }

  void _toggleEditor() => setState(() => _editorOpen = !_editorOpen);

  void _openEditor([String? text]) {
    setState(() {
      if (text != null) {
        _editorText = text.replaceAll('\n', ' ');
        _editorSeed++;
      }
      _editorOpen = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _editorKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
      }
    });
  }

  Future<void> _openSaved() async {
    final bio = await Navigator.of(context).push<Bio>(MaterialPageRoute(builder: (_) => const SavedPage()));
    if (bio != null && mounted) _openEditor(bio.plain);
  }

  Future<void> _openSearch() async {
    final bio = await Navigator.of(context).push<Bio>(MaterialPageRoute(builder: (_) => const SearchPage()));
    if (bio != null && mounted) _openEditor(bio.plain);
  }

  @override
  Widget build(BuildContext context) {
    final tab = _tab;
    return Scaffold(
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: FloatingActionButton(
        tooltip: 'Search',
        backgroundColor: Brand.surface,
        foregroundColor: Brand.redBright,
        elevation: 6,
        shape: const CircleBorder(side: BorderSide(color: Brand.red, width: 1.5)),
        onPressed: _openSearch,
        child: const Icon(Icons.search_rounded),
      ),
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          controller: _scroll,
          slivers: [
            SliverToBoxAdapter(child: _TopBar(onSaved: _openSaved)),
            SliverToBoxAdapter(child: _Hero(onOpenEditor: () => _openEditor())),
            SliverToBoxAdapter(
              child: Column(key: _editorKey, children: [
                _EditorToggle(open: _editorOpen, onTap: _toggleEditor),
                AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _editorOpen
                      ? EditorPanel(key: ValueKey(_editorSeed), initialText: _editorText)
                      : const SizedBox(width: double.infinity),
                ),
              ]),
            ),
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
                    bio: _bio(i),
                    onEdit: (b) => _openEditor(b.plain),
                  ),
                  childCount: _count,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: _count < BioLibrary.maxPerTab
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
                            onPressed: () => setState(() => _count = math.min(_count + _pageSize, BioLibrary.maxPerTab)),
                            child: const Row(mainAxisSize: MainAxisSize.min, children: [
                              Text('Load More', style: TextStyle(fontWeight: FontWeight.w700)),
                              SizedBox(width: 4),
                              Icon(Icons.expand_more_rounded, size: 20),
                            ]),
                          ),
                        ),
                      )
                    : const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 24),
                          child: Text('That is all for this tab. Try another tab or use search.',
                              textAlign: TextAlign.center, style: TextStyle(color: Brand.muted, fontSize: 13)),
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

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onSaved});
  final VoidCallback onSaved;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Brand.border))),
      child: Row(children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [Brand.redBright, Brand.redDark], begin: Alignment.topLeft, end: Alignment.bottomRight),
          ),
          child: const Text('FF', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Colors.white)),
        ),
        const SizedBox(width: 10),
        const Text('FF BIO CODE', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 0.6)),
        const Spacer(),
        IconButton(
          tooltip: 'Saved bios',
          icon: const Icon(Icons.bookmark_border_rounded),
          onPressed: onSaved,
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

class _EditorToggle extends StatelessWidget {
  const _EditorToggle({required this.open, required this.onTap});
  final bool open;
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
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: open ? Brand.red : Brand.border),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(open ? 'Close Bio Code Editor' : 'Open Bio Code Editor',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              const SizedBox(width: 6),
              AnimatedRotation(
                turns: open ? 0.5 : 0,
                duration: const Duration(milliseconds: 200),
                child: const Icon(Icons.expand_more_rounded, size: 20),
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
      TabStrip(index: index, onSelect: onSelect);

  @override
  bool shouldRebuild(_TabsDelegate old) => old.index != index;
}
