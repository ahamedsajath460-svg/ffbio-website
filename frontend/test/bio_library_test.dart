import 'package:flutter_test/flutter_test.dart';
import 'package:ffbio/core/bio_library.dart';
import 'package:ffbio/core/config.dart';

void main() {
  test('every tab builds valid, mostly unique bios within the limit', () {
    for (final tab in bioTabs) {
      final seen = <String>{};
      for (var i = 0; i < BioLibrary.maxPerTab; i++) {
        final b = BioLibrary.bioAt(tab, i);
        expect(b.code.isNotEmpty, isTrue, reason: '${tab.id} #$i');
        expect(b.length, lessThanOrEqualTo(AppConfig.defaultBioLimit), reason: '${tab.id} #$i ${b.code}');
        seen.add(b.code);
      }
      expect(seen.length, greaterThan((BioLibrary.maxPerTab * 0.9).round()), reason: tab.id);
    }
  });

  test('bioAt is deterministic', () {
    final tab = bioTabs.first;
    expect(BioLibrary.bioAt(tab, 5).code, BioLibrary.bioAt(tab, 5).code);
  });

  test('search finds phrases and falls back to the typed text', () {
    expect(BioLibrary.search('booyah').isNotEmpty, isTrue);
    final custom = BioLibrary.search('Zxqv');
    expect(custom.isNotEmpty, isTrue);
    expect(custom.every((b) => b.plain == 'Zxqv'), isTrue);
    expect(BioLibrary.search('   '), isEmpty);
  });
}
