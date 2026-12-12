import 'dart:math' as math;

import 'drum.dart';

/// Intervalo musical entre tambores vizinhos.
class DrumInterval {
  final double semitones;
  final String label;
  final String short;
  const DrumInterval(this.semitones, this.label, this.short);

  static const all = [
    DrumInterval(2, 'Tom inteiro (2 semitons)', '2ª'),
    DrumInterval(3, 'Terça menor (3 semitons)', '3ª m'),
    DrumInterval(4, 'Terça maior (4 semitons)', '3ª M'),
    DrumInterval(5, 'Quarta justa (5 semitons)', '4ª'),
  ];
}

/// Sugestão rápida por estilo: frequência do tom mais agudo + intervalo.
class IntervalStyle {
  final String name;
  final double topHz;
  final double semitones;
  const IntervalStyle(this.name, this.topHz, this.semitones);

  static const all = [
    IntervalStyle('Rock', 220, 5),
    IntervalStyle('Metal', 175, 5),
    IntervalStyle('Pop / Gospel', 247, 4),
    IntervalStyle('Jazz', 330, 4),
    IntervalStyle('Forró / Sertanejo', 262, 3),
  ];
}

/// Frequência [semitones] acima (positivo) ou abaixo (negativo) de [hz].
double shiftSemitones(double hz, double semitones) =>
    hz * math.pow(2, semitones / 12).toDouble();

/// Arredonda para a nota musical mais próxima (com o Lá de referência [a4]).
double snapToNote(double hz, {double a4 = 440}) {
  final n = (12 * math.log(hz / a4) / math.ln2).round();
  return a4 * math.pow(2, n / 12).toDouble();
}

/// Tambores ligados pela escala (toms, surdos e rototons), do mais agudo
/// (menor diâmetro) ao mais grave.
List<Drum> melodicChain(List<Drum> kit) =>
    kit.where((d) => d.type.isMelodicTom).toList()
      ..sort((a, b) {
        final c = a.diameter.compareTo(b.diameter);
        // mesmo diâmetro: tom antes de surdo
        return c != 0 ? c : a.type.index.compareTo(b.type.index);
      });

/// Calcula os alvos novos do kit.
///
/// O tom mais agudo fica em [topHz] e cada tambor seguinte desce
/// [semitones]. O bumbo (se [includeKick]) fica uma quinta abaixo do
/// tambor mais grave da escala. Caixa e percussão não mudam.
Map<Drum, double> planIntervals(List<Drum> kit,
    {required double topHz,
    required double semitones,
    bool snap = false,
    bool includeKick = true,
    double a4 = 440}) {
  final out = <Drum, double>{};
  final chain = melodicChain(kit);
  for (var i = 0; i < chain.length; i++) {
    var hz = shiftSemitones(topHz, -semitones * i);
    if (snap) hz = snapToNote(hz, a4: a4);
    out[chain[i]] = hz;
  }
  if (includeKick) {
    final lowest = chain.isEmpty ? null : out[chain.last];
    if (lowest != null) {
      for (final d in kit.where((d) => d.type == DrumType.kick)) {
        var hz = shiftSemitones(lowest, -7);
        if (snap) hz = snapToNote(hz, a4: a4);
        out[d] = hz;
      }
    }
  }
  return out;
}
