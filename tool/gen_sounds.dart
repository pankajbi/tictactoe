// Generates the game's sound effects as 16-bit mono WAV files.
// Run: dart run tool/gen_sounds.dart
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

void main() {
  Directory('assets/sounds').createSync(recursive: true);
  _write('assets/sounds/tap.wav', _tone([(880, 0.06)]));
  _write('assets/sounds/win.wav',
      _tone([(523, 0.12), (659, 0.12), (784, 0.12), (1047, 0.22)]));
  _write('assets/sounds/draw.wav', _tone([(440, 0.15), (392, 0.2)]));
  stdout.writeln('Wrote 3 files to assets/sounds/');
}

const _rate = 44100;

List<int> _tone(List<(double, double)> notes) {
  final samples = <int>[];
  for (final (freq, seconds) in notes) {
    final n = (_rate * seconds).round();
    for (var i = 0; i < n; i++) {
      final envelope = 1.0 - i / n; // linear decay per note
      final v = sin(2 * pi * freq * i / _rate) * envelope * 0.5;
      samples.add((v * 32767).round());
    }
  }
  return samples;
}

void _write(String path, List<int> samples) {
  final data = ByteData(44 + samples.length * 2);
  void ascii(int offset, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  data.setUint32(4, 36 + samples.length * 2, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  data.setUint32(16, 16, Endian.little); // fmt chunk size
  data.setUint16(20, 1, Endian.little); // PCM
  data.setUint16(22, 1, Endian.little); // mono
  data.setUint32(24, _rate, Endian.little);
  data.setUint32(28, _rate * 2, Endian.little); // byte rate
  data.setUint16(32, 2, Endian.little); // block align
  data.setUint16(34, 16, Endian.little); // bits per sample
  ascii(36, 'data');
  data.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    data.setInt16(44 + i * 2, samples[i], Endian.little);
  }
  File(path).writeAsBytesSync(data.buffer.asUint8List());
}
