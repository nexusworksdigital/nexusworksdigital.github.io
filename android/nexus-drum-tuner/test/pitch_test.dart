import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nexus_drum_tuner/audio/audio_engine.dart';
import 'package:nexus_drum_tuner/audio/fft.dart';
import 'package:nexus_drum_tuner/audio/music.dart';
import 'package:nexus_drum_tuner/audio/pitch.dart';

/// Sinal sintético de tambor: parciais inarmônicos de membrana,
/// fundamental mais fraca que o 2º modo. [offset] é o tempo (s) desde a
/// batida no início do trecho; [hum] soma um zumbido de 60 Hz.
Float64List drum(double f, int n,
    {int sr = 44100, double offset = 0.2, double hum = 0}) {
  final rnd = math.Random(1);
  const modes = [
    [1.0, 0.35, 6.0],
    [1.594, 1.0, 10.0],
    [2.136, 0.6, 12.0],
    [2.296, 0.5, 14.0],
  ];
  final out = Float64List(n);
  for (var i = 0; i < n; i++) {
    final t = offset + i / sr;
    var s = 0.0;
    for (final m in modes) {
      s += m[1] * math.sin(2 * math.pi * f * m[0] * t) * math.exp(-m[2] * t);
    }
    out[i] = s +
        0.003 * (rnd.nextDouble() * 2 - 1) +
        hum * math.sin(2 * math.pi * 60 * t);
  }
  return out;
}

void main() {
  const n = 8192, sr = 44100;
  final fft = FFT(n);

  for (final f in [55.0, 110.0, 147.0, 200.0, 320.0]) {
    test('detecta fundamental de $f Hz', () {
      final db = fft.magnitudeDb(drum(f, n));
      final p = findFundamental(db, sr, n, fmin: 30, fmax: 1200)!;
      expect(centsBetween(p.hz, f).abs(), lessThan(5));
    });
  }

  // Janela curta (logo após o ataque) com zero-padding até 32768.
  final big = FFT(32768);
  for (final f in [47.0, 63.0, 98.0, 131.0, 196.0, 262.0, 415.0]) {
    test('trecho com zero-padding: $f Hz com erro < 3 cents', () {
      final x = drum(f, 8192, offset: 0.025);
      final db = big.magnitudeDbSegment(x, 0, x.length);
      final p = findFundamental(db, sr, 32768, fmin: 40, fmax: 1200)!;
      expect(centsBetween(p.hz, f).abs(), lessThan(3));
    });
  }

  test('ignora o zumbido de 60 Hz que já estava no ambiente', () {
    // espectro do ambiente antes da batida: só ruído + zumbido
    final pre = Float64List(n);
    final rnd = math.Random(5);
    for (var i = 0; i < n; i++) {
      pre[i] = 0.003 * (rnd.nextDouble() * 2 - 1) +
          0.03 * math.sin(2 * math.pi * 60 * i / sr);
    }
    final noise = NoiseProfile(fft.magnitudeDb(pre), sr / n);
    // final da batida de um surdo de 98 Hz, já mais fraca que o zumbido
    final x = drum(98, 8192, offset: 0.4, hum: 0.03);
    final db = big.magnitudeDbSegment(x, 0, x.length);
    final semFiltro = findFundamental(db, sr, 32768, fmin: 45, fmax: 250)!;
    expect(semFiltro.hz, closeTo(60, 1)); // o erro que existia
    final p = findFundamental(db, sr, 32768, fmin: 45, fmax: 250, noise: noise)!;
    expect(centsBetween(p.hz, 98).abs(), lessThan(3));
  });

  test('mede o 2º modo da pele perto de 1,59×', () {
    final x = drum(131, 8192, offset: 0.025);
    final db = big.magnitudeDbSegment(x, 0, x.length);
    final p = findFundamental(db, sr, 32768, fmin: 60, fmax: 450)!;
    final modes = measureHarmonics(db, sr, 32768, p, maxOrder: 3);
    expect(modes.first.ratioTo(p.hz), closeTo(1.594, 0.01));
  });

  test('trecho mínimo cresce para tambores graves', () {
    expect(AudioEngine.minSegmentFor(110), 3072);
    expect(AudioEngine.minSegmentFor(45), greaterThan(6000));
    expect(AudioEngine.minSegmentFor(30), AudioEngine.fftSize);
  });

  test('nota de 196 Hz é G3', () {
    expect(noteFromFreq(196).label, 'G3');
    expect(noteFromFreq(55).label, 'A1');
  });
}
