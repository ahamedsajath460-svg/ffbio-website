import 'package:flutter/material.dart';

import '../core/bio_library.dart';
import '../core/theme.dart';
import 'info_sections.dart';

/// Side menu opened by the 3-line button in the top bar.
class MenuDrawer extends StatelessWidget {
  const MenuDrawer({
    super.key,
    required this.onHome,
    required this.onEditor,
    required this.onSearch,
    required this.onSaved,
    required this.onCategories,
  });
  final VoidCallback onHome, onEditor, onSearch, onSaved, onCategories;

  void _go(BuildContext context, VoidCallback action) {
    Navigator.of(context).pop(); // close the drawer first
    action();
  }

  void _page(BuildContext context, Widget page) {
    Navigator.of(context).pop();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  Widget _item(BuildContext context, IconData icon, String label, VoidCallback onTap) => ListTile(
        leading: Icon(icon, color: Brand.redBright, size: 22),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
        trailing: const Icon(Icons.chevron_right_rounded, color: Brand.muted, size: 20),
        dense: true,
        visualDensity: const VisualDensity(vertical: 0.5),
        onTap: onTap,
      );

  Widget _heading(String s) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
        child: Text(s.toUpperCase(),
            style: const TextStyle(color: Brand.muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
      );

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Brand.surface,
      width: 300,
      child: SafeArea(
        child: ListView(padding: EdgeInsets.zero, children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 12, 16),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Brand.border))),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset('assets/logo.png', width: 40, height: 40, fit: BoxFit.cover),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text('FF BIO CODE', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, letterSpacing: 0.6)),
              ),
              IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.of(context).pop()),
            ]),
          ),
          _heading('Main'),
          _item(context, Icons.home_rounded, 'Home', () => _go(context, onHome)),
          _item(context, Icons.edit_note_rounded, 'Bio Code Editor', () => _go(context, onEditor)),
          _item(context, Icons.search_rounded, 'Search Bio', () => _go(context, onSearch)),
          _item(context, Icons.grid_view_rounded, 'Categories', () => _go(context, onCategories)),
          _item(context, Icons.bookmark_border_rounded, 'Saved Bios', () => _go(context, onSaved)),
          _heading('Help & Info'),
          _item(context, Icons.menu_book_rounded, 'How to Use', () => _page(context, const HowToPage())),
          _item(context, Icons.info_outline_rounded, 'About Us', () => _page(context, const AboutPage())),
          _item(context, Icons.privacy_tip_outlined, 'Privacy Policy', () => _page(context, const PrivacyPage())),
          _item(context, Icons.gavel_rounded, 'Disclaimer', () => _page(context, const DisclaimerPage())),
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text('© 2026 FF Bio Code', style: TextStyle(color: Brand.muted, fontSize: 11.5)),
          ),
        ]),
      ),
    );
  }
}

/// Lists every tab (Trending, Premium, categories...). Pops with the tab index.
class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key, required this.current});
  final int current;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Categories', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: bioTabs.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          final selected = i == current;
          return Material(
            color: Brand.surface,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.of(context).pop(i),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: selected ? Brand.red : Brand.border),
                ),
                child: Row(children: [
                  Expanded(child: Text(bioTabs[i].label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                  Icon(selected ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
                      color: selected ? Brand.redBright : Brand.muted, size: 20),
                ]),
              ),
            ),
          );
        },
      ),
    );
  }
}

class HowToPage extends StatelessWidget {
  const HowToPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('How to Use', style: TextStyle(fontWeight: FontWeight.w800))),
        body: const SingleChildScrollView(child: InfoSections()),
      );
}

/// Simple titled-text page used by About, Privacy and Disclaimer.
class _TextPage extends StatelessWidget {
  const _TextPage({required this.title, required this.sections});
  final String title;
  final List<(String, String)> sections;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        for (final s in sections)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Brand.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Brand.border),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.$1, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 8),
              Text(s.$2, style: const TextStyle(color: Brand.muted, fontSize: 13.5, height: 1.5)),
            ]),
          ),
      ]),
    );
  }
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});
  @override
  Widget build(BuildContext context) => const _TextPage(title: 'About Us', sections: [
        ('FF Bio Code',
            'FF Bio Code is a free tool for the Free Fire community. Pick a ready-made colourful bio, or make your own '
                'in the Bio Code Editor, then copy it and paste it into your Free Fire profile.'),
        ('What you can do',
            'Browse Trending, Premium and Premium Coloured bios, search by word or your own name, choose colours in the '
                'editor, see a live preview, copy with one tap and keep your favourites in Saved.'),
        ('Made for players',
            'The app works in your browser, needs no account and is free to use.'),
      ]);
}

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});
  @override
  Widget build(BuildContext context) => const _TextPage(title: 'Privacy Policy', sections: [
        ('No account needed',
            'You do not have to sign up or give your name, email or phone number to use FF Bio Code.'),
        ('What is stored',
            'Your favourite bios and your copy history are saved only in your own browser on your device. '
                'They are not sent to any server. Clearing your browser data removes them.'),
        ('Text you type',
            'Text you type in the editor or search is used on your device to build the bio preview. '
                'It is not uploaded by the app.'),
        ('Hosting',
            'The website is hosted on GitHub Pages, which may keep standard server logs (for example IP address and '
                'browser type) under its own privacy policy.'),
      ]);
}

class DisclaimerPage extends StatelessWidget {
  const DisclaimerPage({super.key});
  @override
  Widget build(BuildContext context) => const _TextPage(title: 'Disclaimer', sections: [
        ('Unofficial tool',
            'FF Bio Code is an unofficial, fan-made tool. It is not affiliated with, endorsed by or connected to '
                'Garena or Free Fire.'),
        ('Colours may differ',
            'Colours and symbols can look different in the game depending on the game version and your device. '
                'Always check your bio inside Free Fire after pasting it.'),
        ('Account help',
            'For official account help, use the official Free Fire support.'),
      ]);
}
