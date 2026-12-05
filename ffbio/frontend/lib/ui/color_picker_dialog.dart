import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/bio_generator.dart';

/// Dependency-free RGB picker: three sliders plus a hex field.
/// Width adapts (max 360) and the content scrolls, so it fits 320 px phones
/// and landscape screens with the keyboard open.
class ColorPickerDialog extends StatefulWidget {
  const ColorPickerDialog({super.key, required this.initial});
  final Rgb initial;
  @override
  State<ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<ColorPickerDialog> {
  late double _r = widget.initial.r.toDouble();
  late double _g = widget.initial.g.toDouble();
  late double _b = widget.initial.b.toDouble();
  late final TextEditingController _hex = TextEditingController(text: widget.initial.hex);

  Rgb get _rgb => Rgb(_r.round(), _g.round(), _b.round());

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  Widget _slider(String label, double value, Color active, ValueChanged<double> onChanged) => Row(children: [
        SizedBox(width: 18, child: Text(label)),
        Expanded(
          child: Slider(
            value: value,
            min: 0,
            max: 255,
            activeColor: active,
            onChanged: (v) => setState(() {
              onChanged(v);
              _hex.text = _rgb.hex;
            }),
          ),
        ),
        SizedBox(width: 32, child: Text('${value.round()}', textAlign: TextAlign.end)),
      ]);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Pick a colour', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Container(height: 56, decoration: BoxDecoration(color: _rgb.color, borderRadius: BorderRadius.circular(12))),
            const SizedBox(height: 8),
            _slider('R', _r, Colors.red, (v) => _r = v),
            _slider('G', _g, Colors.green, (v) => _g = v),
            _slider('B', _b, Colors.blue, (v) => _b = v),
            TextField(
              controller: _hex,
              autocorrect: false,
              decoration: const InputDecoration(prefixText: '#', labelText: 'Hex'),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9a-fA-F]')), LengthLimitingTextInputFormatter(6)],
              onChanged: (v) {
                final c = Rgb.tryParse(v);
                if (c != null) {
                  setState(() {
                    _r = c.r.toDouble();
                    _g = c.g.toDouble();
                    _b = c.b.toDouble();
                  });
                }
              },
            ),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              const SizedBox(width: 8),
              FilledButton(onPressed: () => Navigator.pop(context, _rgb), child: const Text('Apply')),
            ]),
          ]),
        ),
      ),
    );
  }
}
