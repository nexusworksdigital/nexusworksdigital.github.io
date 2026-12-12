import 'package:flutter_test/flutter_test.dart';
import 'package:nexus_drum_tuner/audio/music.dart';
import 'package:nexus_drum_tuner/models/drum.dart';
import 'package:nexus_drum_tuner/models/intervals.dart';
import 'package:nexus_drum_tuner/models/lug_order.dart';
import 'package:nexus_drum_tuner/models/preset.dart';

void main() {
  group('ordem em estrela', () {
    test('8 parafusos: 1 5 3 7 2 6 4 8', () {
      expect(lugOrder(8).map((i) => i + 1), [1, 5, 3, 7, 2, 6, 4, 8]);
    });
    test('10 parafusos: 1 6 3 8 5 10 2 7 4 9', () {
      expect(lugOrder(10).map((i) => i + 1), [1, 6, 3, 8, 5, 10, 2, 7, 4, 9]);
    });
    test('5 parafusos: pentagrama', () {
      expect(lugOrder(5).map((i) => i + 1), [1, 3, 5, 2, 4]);
    });
    for (final n in [4, 5, 6, 8, 10, 12]) {
      test('$n parafusos: passa por todos uma vez', () {
        expect([...lugOrder(n)]..sort(), List.generate(n, (i) => i));
      });
    }
    test('horário e próximo parafuso', () {
      expect(lugOrder(6, star: false), [0, 1, 2, 3, 4, 5]);
      expect(nextLug(0, 8), 4);
      expect(nextLug(7, 8), 0);
    });
  });

  group('calculadora de intervalos', () {
    final kit = Preset.builtIns().first.drums.map((d) => d.toDrum(d.name)).toList();

    test('quartas a partir de 220 Hz', () {
      final plan = planIntervals(kit, topHz: 220, semitones: 5, includeKick: false);
      final chain = melodicChain(kit);
      expect(plan.length, chain.length);
      for (var i = 1; i < chain.length; i++) {
        expect(centsBetween(plan[chain[i - 1]]!, plan[chain[i]]!), closeTo(500, 0.01));
      }
      // caixa não muda
      expect(plan.keys.any((d) => d.type == DrumType.snare), isFalse);
    });

    test('bumbo uma quinta abaixo do surdo mais grave', () {
      final plan = planIntervals(kit, topHz: 220, semitones: 5);
      final kick = plan.entries.firstWhere((e) => e.key.type == DrumType.kick).value;
      final lowest = plan[melodicChain(kit).last]!;
      expect(centsBetween(lowest, kick), closeTo(700, 0.01));
    });

    test('ajustar às notas deixa tudo em nota exata', () {
      final plan = planIntervals(kit, topHz: 223, semitones: 4, snap: true);
      for (final hz in plan.values) {
        expect(noteFromFreq(hz).cents.abs(), lessThan(0.01));
      }
    });
  });

  test('preset de samba usa a percussão brasileira', () {
    final samba = Preset.builtIns().firstWhere((p) => p.id == 'samba');
    expect(samba.drums.where((d) => d.type == DrumType.surdoSamba).length, 3);
    expect(samba.image, 'assets/img/preset_rock.jpg');
    for (final t in DrumType.values) {
      expect(t.lugOptions, contains(t.defaultLugs));
      final (lo, hi) = t.range;
      expect(hi, greaterThan(lo));
    }
  });
}
