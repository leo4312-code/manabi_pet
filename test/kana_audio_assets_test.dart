import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:manabi_pet/services/kana_catalog.dart';

void main() {
  test(
      'all 46 bundled recordings are valid non-silent PCM and match playback volume',
      () {
    expect(KanaCatalog.audioFiles.keys.toSet(), KanaCatalog.kana.toSet());
    expect(KanaCatalog.audioFiles.values.toSet(), hasLength(46));
    final levels = <double>[];
    for (final kana in KanaCatalog.kana) {
      final bytes =
          File('assets/audio/hiragana/${KanaCatalog.audioFiles[kana]}')
              .readAsBytesSync();
      final data = ByteData.sublistView(bytes);
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF', reason: kana);
      expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WAVE', reason: kana);
      var active = 0;
      var energy = 0.0;
      var sampleCount = 0;
      for (var offset = 12; offset + 8 <= bytes.length;) {
        final tag = String.fromCharCodes(bytes.sublist(offset, offset + 4));
        final length = data.getUint32(offset + 4, Endian.little);
        final start = offset + 8;
        expect(start + length, lessThanOrEqualTo(bytes.length));
        if (tag == 'fmt ') {
          expect(data.getUint16(start, Endian.little), 1);
          expect(data.getUint16(start + 2, Endian.little), 1);
          expect(data.getUint32(start + 4, Endian.little), 44100);
          expect(data.getUint16(start + 14, Endian.little), 16);
        }
        if (tag == 'data') {
          sampleCount = length ~/ 2;
          for (var i = start; i < start + length; i += 2) {
            final sample = data.getInt16(i, Endian.little);
            if (sample.abs() > 327) {
              energy += pow(sample / 32768, 2);
              active++;
            }
          }
        }
        offset = start + length + length % 2;
      }
      expect(active, greaterThan(0), reason: kana);
      expect(sampleCount / 44100, inInclusiveRange(.5, 1));
      final volume = KanaCatalog.volumeFor(kana);
      expect(volume, inInclusiveRange(.0, .85));
      levels.add(sqrt(energy / active) * volume);
    }
    expect(levels.reduce(max) - levels.reduce(min), lessThan(.00003));
  });
}
