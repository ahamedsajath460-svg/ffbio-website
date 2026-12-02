import 'package:flutter/material.dart';

import '../core/bio_generator.dart';
import '../core/bio_parser.dart';
import '../core/config.dart';
import '../core/lib_data.dart';
import '../core/theme.dart';
import '../data/models.dart';
import 'app_scope.dart';
import 'bio_preview.dart';
import 'color_picker_dialog.dart';
import 'copy_action.dart';

/// The "Bio Code Editor": type text, pick colours, see a live preview, copy.
/// Create it with a new key to reset it to another starting text.
class EditorPanel extends StatefulWidget {
  const EditorPanel({super.key, required this.initialText});
  final String initialText;
  @override
  State<EditorPanel> createState() => _EditorPanelState();
}

class _EditorPanelState extends State<EditorPanel> {
  late final TextEditingController _text = TextEditingController(text: widget.initialText);
  int _palette = 0; // index into libPalettes, -1 = custom colours
  late List<Rgb> _stops = _fromPalette(0);
  BioMode _mode = BioMode.gradient;
  bool _bold = false, _italic = false;

  static List<Rgb> _fromPalette(int i) => [for (final c in libPalettes[i].colors) Rgb.fromInt(c)];

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pick({required bool end}) async {
    final picked = await showDialog<Rgb>(
      context: context,
      builder: (_) => ColorPickerDialog(initial: end ? _stops.last : _stops.first),
    );
    if (picked == null || !mounted) return;
    setState(() {
      final next = List<Rgb>.of(_stops);
      if (end) {
        if (next.length == 1) {
          next.add(picked);
        } else {
          next[next.length - 1] = picked;
        }
      } else {
        next[0] = picked;
      }
      _stops = next;
      _palette = -1;
    });
  }

  Widget _swatch(List<Rgb> colors, {required bool selected, required VoidCallback onTap, String? tip}) {
    final gradient = colors.length == 1
        ? LinearGradient(colors: [colors.first.color, colors.first.color])
        : LinearGradient(colors: [for (final c in colors) c.color]);
    return Tooltip(
      message: tip ?? '',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 46,
          height: 32,
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: selected ? Colors.white : Brand.border, width: selected ? 2 : 1),
          ),
        ),
      ),
    );
  }

  Widget _label(String s) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(s, style: const TextStyle(fontSize: 12, color: Brand.muted, fontWeight: FontWeight.w600)),
      );

  Widget _chip(String label, bool selected, VoidCallback onTap) => ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        selectedColor: Brand.red,
        backgroundColor: Brand.surface2,
        side: BorderSide(color: selected ? Brand.redBright : Brand.border),
        labelStyle: TextStyle(color: selected ? Colors.white : Brand.text, fontSize: 13),
        onSelected: (_) => onTap(),
      );

  @override
  Widget build(BuildContext context) {
    const limit = AppConfig.defaultBioLimit;
    final raw = _text.text;
    final hasText = raw.trim().isNotEmpty;
    final result = generateBio(
      BioOptions(text: raw, stops: _stops, mode: _mode, bold: _bold, italic: _italic),
      limit: limit,
    );
    final store = AppScope.of(context).store;
    final bio = Bio.custom(result.code, raw);

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Brand.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Brand.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(
          controller: _text,
          maxLength: 60,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'Your name or text',
            counterText: '',
            filled: true,
            fillColor: Brand.preview,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Brand.border)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Brand.border)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Brand.red, width: 1.5)),
          ),
        ),
        const SizedBox(height: 14),
        _label('Colour style'),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: libPalettes.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => Center(
              child: _swatch(
                _fromPalette(i),
                selected: _palette == i,
                tip: libPalettes[i].name,
                onTap: () => setState(() {
                  _palette = i;
                  _stops = _fromPalette(i);
                }),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          const Text('Custom colours', style: TextStyle(fontSize: 12, color: Brand.muted, fontWeight: FontWeight.w600)),
          const Spacer(),
          _swatch([_stops.first], selected: _palette == -1, tip: 'Start colour', onTap: () => _pick(end: false)),
          const SizedBox(width: 8),
          _swatch([_stops.last], selected: _palette == -1, tip: 'End colour', onTap: () => _pick(end: true)),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 6, children: [
          _chip('Gradient', _mode == BioMode.gradient, () => setState(() => _mode = BioMode.gradient)),
          _chip('Cycle', _mode == BioMode.cycle, () => setState(() => _mode = BioMode.cycle)),
          _chip('Bold', _bold, () => setState(() => _bold = !_bold)),
          _chip('Italic', _italic, () => setState(() => _italic = !_italic)),
        ]),
        const SizedBox(height: 14),
        _label('Live preview'),
        hasText
            ? BioPreview(spans: parseBio(result.code), boxed: true, fontSize: 20, align: TextAlign.center)
            : Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Brand.preview,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Brand.border),
                ),
                child: const Text('Type something to see your bio',
                    textAlign: TextAlign.center, style: TextStyle(color: Brand.muted)),
              ),
        const SizedBox(height: 10),
        if (hasText)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Brand.surface2, borderRadius: BorderRadius.circular(10)),
            child: SelectableText(result.code,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5, color: Brand.muted)),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 10),
          child: Text(
            result.fits ? '${result.length} / $limit characters' : '${result.length} / $limit characters - too long, shorten the text',
            style: TextStyle(fontSize: 12, color: result.fits ? Brand.muted : Brand.redBright),
          ),
        ),
        Row(children: [
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Brand.red,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 46),
              ),
              onPressed: hasText && result.fits ? () => copyBio(context, bio) : null,
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Copy Bio Code'),
            ),
          ),
          const SizedBox(width: 10),
          ListenableBuilder(
            listenable: store,
            builder: (context, _) {
              final fav = hasText && store.isFavorite(result.code);
              return OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(52, 46),
                  foregroundColor: fav ? Brand.redBright : Brand.text,
                  side: BorderSide(color: fav ? Brand.redBright : Brand.border),
                ),
                onPressed: hasText && result.fits
                    ? () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final ok = await store.toggleFavorite(bio);
                        if (!ok) {
                          messenger.showSnackBar(const SnackBar(content: Text('Favourites are full. Remove some to add more.')));
                        }
                      }
                    : null,
                child: Icon(fav ? Icons.favorite : Icons.favorite_border),
              );
            },
          ),
        ]),
      ]),
    );
  }
}
