import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/bio_parser.dart';
import '../core/theme.dart';
import '../data/models.dart';
import 'app_scope.dart';
import 'bio_preview.dart';
import 'copy_action.dart';

/// Fixed-height card: dark preview box on top, label + edit + copy below.
/// The height grows with the user's text-size setting (clamped in main.dart).
class BioCard extends StatefulWidget {
  const BioCard({super.key, required this.bio, this.onEdit});
  final Bio bio;

  /// Called when the pencil is tapped (opens the editor with this bio's text).
  final ValueChanged<Bio>? onEdit;

  static double heightOf(BuildContext context) {
    final scale = math.max(1.0, math.min(1.5, MediaQuery.textScalerOf(context).scale(1)));
    return 196 + (scale - 1.0) * 70;
  }

  @override
  State<BioCard> createState() => _BioCardState();
}

class _BioCardState extends State<BioCard> {
  // Parsed once per mounted card and released when the card scrolls off-screen.
  late List<BioSpan> _spans = parseBioCached(widget.bio.code);

  @override
  void didUpdateWidget(BioCard old) {
    super.didUpdateWidget(old);
    if (old.bio.code != widget.bio.code) _spans = parseBioCached(widget.bio.code);
  }

  String get _label {
    final c = widget.bio.category;
    if (c == 'custom') return 'Custom Bio';
    return '$c Bios';
  }

  @override
  Widget build(BuildContext context) {
    final bio = widget.bio;
    final store = AppScope.of(context).store;
    return RepaintBoundary(
      child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Brand.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Brand.border),
      ),
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Brand.preview,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF1B1B1F)),
              ),
              child: Stack(
                children: [
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                      child: BioPreview(spans: _spans, maxLines: 5, fontSize: 13, align: TextAlign.center),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: ListenableBuilder(
                      listenable: store,
                      builder: (context, _) {
                        final fav = store.isFavorite(bio.code);
                        return IconButton(
                          tooltip: fav ? 'Remove favourite' : 'Add to favourites',
                          constraints: const BoxConstraints.tightFor(width: 34, height: 34),
                          padding: EdgeInsets.zero,
                          iconSize: 16,
                          icon: Icon(fav ? Icons.favorite : Icons.favorite_border,
                              color: fav ? Brand.redBright : Brand.muted),
                          onPressed: () => _toggleFav(context),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 34,
            child: Row(
              children: [
                // Shrinks and ellipsizes on narrow phones instead of overflowing.
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: Brand.surface2,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Brand.border),
                      ),
                      child: Text(_label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 9.5, color: Brand.muted)),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Edit in editor',
                  constraints: const BoxConstraints.tightFor(width: 34, height: 34),
                  padding: EdgeInsets.zero,
                  iconSize: 18,
                  color: Brand.text,
                  icon: const Icon(Icons.edit_rounded),
                  onPressed: widget.onEdit == null ? null : () => widget.onEdit!(bio),
                ),
                IconButton(
                  tooltip: 'Copy',
                  constraints: const BoxConstraints.tightFor(width: 34, height: 34),
                  padding: EdgeInsets.zero,
                  iconSize: 18,
                  color: Brand.redBright,
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () => copyBio(context, bio),
                ),
              ],
            ),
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
