import 'package:flutter/material.dart';

import '../core/bio_parser.dart';
import '../core/theme.dart';

/// Renders a parsed bio with its colours on a dark "in-game" background.
class BioPreview extends StatelessWidget {
  const BioPreview({
    super.key,
    required this.spans,
    this.maxLines,
    this.fontSize = 18,
    this.boxed = false,
    this.align = TextAlign.start,
  });
  final List<BioSpan> spans;
  final int? maxLines;
  final double fontSize;
  final bool boxed;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    final text = Text.rich(
      TextSpan(children: [
        for (final s in spans)
          TextSpan(
            text: s.text,
            style: TextStyle(
              color: s.color ?? Colors.white,
              fontWeight: s.bold ? FontWeight.w800 : FontWeight.w500,
              fontStyle: s.italic ? FontStyle.italic : FontStyle.normal,
            ),
          ),
      ]),
      style: TextStyle(fontSize: fontSize, height: 1.3),
      textAlign: align,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
    if (!boxed) return text;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Brand.preview,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Brand.border),
      ),
      child: text,
    );
  }
}
