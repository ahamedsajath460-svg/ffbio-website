import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/bio_library.dart';
import '../core/theme.dart';

/// Pinned chip bar with scroll arrows: Trending | Premium | Premium Coloured | ...
class TabStrip extends StatefulWidget {
  const TabStrip({super.key, required this.index, required this.onSelect});
  final int index;
  final ValueChanged<int> onSelect;
  @override
  State<TabStrip> createState() => _TabStripState();
}

class _TabStripState extends State<TabStrip> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _scrollBy(double dx) {
    if (!_controller.hasClients) return;
    final target = math.max(0.0, math.min(_controller.offset + dx, _controller.position.maxScrollExtent));
    _controller.animateTo(target, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  Widget _arrow(IconData icon, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: InkResponse(
          onTap: onTap,
          radius: 20,
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: Brand.surface2,
              shape: BoxShape.circle,
              border: Border.all(color: Brand.border),
            ),
            child: Icon(icon, size: 18, color: Brand.text),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xF2070708),
        border: Border(bottom: BorderSide(color: Brand.border)),
        boxShadow: [BoxShadow(color: Color(0x99000000), blurRadius: 12, offset: Offset(0, 4))],
      ),
      alignment: Alignment.center,
      child: Row(children: [
        _arrow(Icons.chevron_left_rounded, () => _scrollBy(-180)),
        Expanded(
          child: ListView.separated(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            itemCount: bioTabs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final selected = i == widget.index;
              return Center(
                child: GestureDetector(
                  onTap: () => widget.onSelect(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: selected ? Brand.red : Brand.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: selected ? Brand.redBright : Brand.border),
                      boxShadow: selected
                          ? [BoxShadow(color: Brand.red.withOpacity(0.45), blurRadius: 10)]
                          : null,
                    ),
                    child: Text(
                      bioTabs[i].label,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? Colors.white : Brand.text,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        _arrow(Icons.chevron_right_rounded, () => _scrollBy(180)),
      ]),
    );
  }
}
