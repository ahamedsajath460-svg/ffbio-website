import 'package:flutter_test/flutter_test.dart';
import 'package:ffbio/core/bio_generator.dart';
import 'package:ffbio/core/bio_parser.dart';

void main() {
  const red = Rgb(255, 0, 0), blue = Rgb(0, 0, 255), green = Rgb(0, 255, 0);

  String gen(BioOptions o) => generateBio(o, limit: 100).code;

  // Same golden vectors as backend/internal/bio/generator_test.go
  test('golden vectors match the Go implementation', () {
    expect(gen(const BioOptions(text: 'AB', stops: [red, blue], segment: 1)), '[FF0000]A[0000FF]B');
    expect(gen(const BioOptions(text: 'ABC', stops: [red, blue], segment: 1)), '[FF0000]A[800080]B[0000FF]C');
    expect(gen(const BioOptions(text: 'ABCD', stops: [red, green], mode: BioMode.cycle, segment: 2)), '[FF0000]AB[00FF00]CD');
    expect(gen(const BioOptions(text: 'AB', stops: [red], segment: 1)), '[FF0000]AB');
    expect(gen(const BioOptions(text: 'A', stops: [red], segment: 1, bold: true, italic: true)), '[b][i][FF0000]A');
    expect(gen(const BioOptions(text: 'A B', stops: [red, blue], segment: 1)), '[FF0000]A [0000FF]B');
    expect(gen(const BioOptions(text: 'Hi', stops: [])), 'Hi');
  });

  test('auto fit respects the limit', () {
    final r = generateBio(const BioOptions(text: 'Hello World!', stops: [red, blue]), limit: 100);
    expect(r.fits, isTrue);
    expect(r.length, lessThanOrEqualTo(100));
    expect(generateBio(const BioOptions(text: 'Hello World!', stops: [red, blue]), limit: 10).fits, isFalse);
  });

  test('parser round-trips generated code', () {
    final spans = parseBio('[b][FF0000]Hi [00FF00]Yo');
    expect(spans.map((s) => s.text).join(), 'Hi Yo');
    expect(spans.first.bold, isTrue);
    expect(spans.length, 2);
  });
}
