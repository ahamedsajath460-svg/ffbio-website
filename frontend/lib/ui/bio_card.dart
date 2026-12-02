import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/bio_parser.dart';
import '../data/models.dart';
import 'app_scope.dart';
import 'bio_preview.dart';
import 'copy_action.dart';

/// Fixed-height card so lists can be laid out without measuring every child.
/// The height grows with the user's text-size setting (clamped in main.dart).
class BioCard extends StatefulWidget {
  const BioCard({super.key, required this.bio});
  final Bio bio;

  static double heightOf(BuildContext context) {
    final scale = math.max(1.0, math.min(1.5, MediaQuery.textScalerOf(context).scale(1)));
    return 176 + (scale - 1.0) * 112;
  }

  @override
  State<BioCard> createState() => _BioCardState();
}

class _BioCardState extends State<BioCard> {
  // Parsed once per mounted card and released when the card scrolls off-screen.
  late List<BioSpan> _spans = parseBio(widget.bio.code);

  @override
  void didUpdateWidget(BioCard old) {
    super.didUpdateWidget(old);
    if (old.bio.code != widget.bio.code) _spans = parseBio(widget.bio.code);
  }

  @override
  Widget build(BuildContext context) {
    final bio = widget.bio;
    final store = AppScope.of(context).store;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: const Color(0xFF171722),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 6, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(color: const Color(0xFF07070C), borderRadius: BorderRadius.circular(10)),
              child: BioPreview(spans: _spans, maxLines: 1, fontSize: 17),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(
                  bio.code,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontFamily: 'monospace', fontSize: 11.5, color: scheme.onSurfaceVariant),
                ),
              ),
            ),
            Row(
              children: [
                // Shrinks and ellipsizes on narrow phones instead of overflowing.
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(20)),
                      child: Text('${bio.category} · ${bio.length}',
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5)),
                    ),
                  ),
                ),
                ListenableBuilder(
                  listenable: store,
                  builder: (context, _) {
                    final fav = store.isFavorite(bio.code);
                    return IconButton(
                      tooltip: fav ? 'Remove favourite' : 'Add to favourites',
                      icon: Icon(fav ? Icons.favorite : Icons.favorite_border, color: fav ? Colors.pinkAccent : null),
                      onPressed: () => _toggleFav(context),
                    );
                  },
                ),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: () => copyBio(context, bio),
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copy'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleFav(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await AppScope.of(context).store.toggleFavorite(widget.bio);
    if (!ok) {
      messenger.showSnackBar(const SnackBar(content: Text('Favourites are full. Remove some to add more.')));
    }
  }
}
