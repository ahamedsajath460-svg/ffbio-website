import 'package:flutter/material.dart';

import '../core/theme.dart';

/// "How to use", "Common mistakes" and the disclaimer shown under the grid.
class InfoSections extends StatelessWidget {
  const InfoSections({super.key});

  static const _steps = <(String, String)>[
    ('Choose your favorite Bio Code', 'Pick a bio you like from the list above, or make your own in the editor.'),
    ('Click Copy', 'Tap the copy icon on the card. If copying is blocked by your browser, select the code and copy it manually.'),
    ('Open Garena Free Fire', 'Launch Free Fire or Free Fire MAX on your device and log in to your account.'),
    ('Go to Profile', 'Open your profile and tap the bio / signature field to edit it.'),
    ('Paste and save', 'Paste the code, save it, then check that the colours show correctly in the game.'),
  ];

  static const _mistakes = <String>[
    'Copying extra spaces before or after the code, which can make the bio look uneven.',
    'Using unsupported symbols that may appear as blank boxes or disappear after saving.',
    'Going over the character limit with long text, repeated symbols or too many colours.',
    'Assuming the preview here is identical to the game: always check inside Free Fire.',
    'Pasting the code into the wrong profile field, or replacing only part of the bio.',
  ];

  Widget _title(String s) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 28, 16, 12),
        child: Text(s, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Brand.text)),
      );

  Widget _card({required Widget child}) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Brand.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Brand.border),
        ),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _title('How to Use FF Bio Codes'),
      _card(
        child: Column(children: [
          for (var i = 0; i < _steps.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == _steps.length - 1 ? 0 : 16),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Brand.surface2,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Brand.redDark),
                  ),
                  child: Text('${i + 1}',
                      style: const TextStyle(color: Brand.redBright, fontWeight: FontWeight.w800, fontSize: 13)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_steps[i].$1, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                    const SizedBox(height: 3),
                    Text(_steps[i].$2, style: const TextStyle(color: Brand.muted, fontSize: 13, height: 1.4)),
                  ]),
                ),
              ]),
            ),
        ]),
      ),
      _title('Common Mistakes to Avoid'),
      _card(
        child: Column(children: [
          for (var i = 0; i < _mistakes.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == _mistakes.length - 1 ? 0 : 12),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 20,
                  height: 20,
                  margin: const EdgeInsets.only(top: 1),
                  decoration: const BoxDecoration(color: Brand.red, shape: BoxShape.circle),
                  child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(_mistakes[i], style: const TextStyle(color: Brand.muted, fontSize: 13, height: 1.4))),
              ]),
            ),
        ]),
      ),
      _title('Important Disclaimer'),
      _card(
        child: const Text(
          'FF Bio Code is an unofficial, fan-made tool. It is not affiliated with, endorsed by or connected to '
          'Garena or Free Fire. Colours and symbols can look different in the game depending on the game version '
          'and your device. For official account help, use the official Free Fire support.',
          style: TextStyle(color: Brand.muted, fontSize: 13, height: 1.5),
        ),
      ),
      const Padding(
        padding: EdgeInsets.fromLTRB(16, 28, 16, 96),
        child: Center(
          child: Text('© 2026 FF Bio Code · Made for the Free Fire community',
              textAlign: TextAlign.center, style: TextStyle(color: Brand.muted, fontSize: 11.5)),
        ),
      ),
    ]);
  }
}
