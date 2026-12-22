import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('iOS Adhan sound is playable as a short custom alert', () {
    final bytes = File('ios/Runner/adhan_cc0.caf').readAsBytesSync();
    final data = ByteData.sublistView(bytes);
    String tag(int offset) =>
        String.fromCharCodes(bytes.sublist(offset, offset + 4));

    expect(tag(0), 'caff');
    double? sampleRate;
    int? bytesPerPacket;
    int? framesPerPacket;
    int? audioBytes;
    for (var offset = 8; offset + 12 <= bytes.length;) {
      final name = tag(offset);
      final length = data.getUint64(offset + 4);
      final chunk = offset + 12;
      expect(chunk + length, lessThanOrEqualTo(bytes.length));
      if (name == 'desc') {
        sampleRate = data.getFloat64(chunk);
        expect(tag(chunk + 8), 'lpcm');
        bytesPerPacket = data.getUint32(chunk + 16);
        framesPerPacket = data.getUint32(chunk + 20);
      } else if (name == 'data') {
        audioBytes = length - 4; // CAF data starts with an edit count.
      }
      offset = chunk + length;
    }
    expect(sampleRate, isNotNull);
    expect(bytesPerPacket, greaterThan(0));
    expect(framesPerPacket, greaterThan(0));
    expect(audioBytes, isNotNull);
    final seconds =
        audioBytes! / bytesPerPacket! * framesPerPacket! / sampleRate!;
    expect(seconds, lessThan(30));
  });
}
