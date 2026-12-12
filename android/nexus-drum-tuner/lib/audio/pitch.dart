import 'dart:typed_data';

class Peak {
  final double hz;
  final double db;
  final double prominence; // dB acima do ruído do espectro
  const Peak(this.hz, this.db, this.prominence);
}

/// Um modo de vibração da pele. [order] 1 é a fundamental; os demais são
/// os modos seguintes da membrana (não são múltiplos inteiros: tambor não
/// tem harmônicos como uma corda).
class Harmonic {
  final int order;
  final double hz;
  final double relDb; // dB relativo à fundamental
  const Harmonic(this.order, this.hz, this.relDb);

  /// Razão em relação à fundamental (ex.: 1,59× para o 2º modo).
  double ratioTo(double fundamentalHz) => hz / fundamentalHz;
}

/// Razões teóricas dos modos de uma membrana circular ideal, em relação à
/// fundamental (0,1): (1,1), (2,1), (0,2), (3,1), (1,2).
const membraneModeRatios = [1.594, 2.136, 2.296, 2.653, 2.918];

/// Perfil de ruído do ambiente (espectro em dB medido entre as batidas).
/// Picos que já estavam no ambiente, como o zumbido de 60/120 Hz da rede
/// elétrica, são ignorados na detecção.
class NoiseProfile {
  final Float64List db;
  final double binHz;
  const NoiseProfile(this.db, this.binHz);

  /// Nível do ruído perto de [hz] (maior valor em ±1 bin).
  double at(double hz) {
    final k = (hz / binHz).round();
    var m = -200.0;
    for (var i = k - 1; i <= k + 1; i++) {
      if (i >= 0 && i < db.length && db[i] > m) m = db[i];
    }
    return m;
  }
}

/// Detecta a fundamental de um tambor.
/// Tambores têm parciais inarmônicos, e o mais forte nem sempre é o
/// fundamental. Regra: entre os picos até [window] dB abaixo do maior,
/// escolhe o de frequência mais baixa. Interpolação parabólica no pico.
/// Com [noise], ignora picos que não ficam pelo menos [noiseMargin] dB
/// acima do que já existia no ambiente antes da batida.
Peak? findFundamental(Float64List db, int sampleRate, int fftSize,
    {double fmin = 40,
    double fmax = 1200,
    double window = 15,
    NoiseProfile? noise,
    double noiseMargin = 10}) {
  final binHz = sampleRate / fftSize;
  final lo = (fmin / binHz).floor().clamp(2, db.length - 3);
  final hi = (fmax / binHz).ceil().clamp(lo + 1, db.length - 2);

  final peaks = <int>[];
  var gmax = -1e9;
  for (var i = lo; i < hi; i++) {
    if (db[i] > db[i - 1] && db[i] >= db[i + 1]) {
      if (noise != null && db[i] - noise.at(i * binHz) < noiseMargin) continue;
      peaks.add(i);
      if (db[i] > gmax) gmax = db[i];
    }
  }
  if (peaks.isEmpty) return null;

  final k = peaks.firstWhere((i) => db[i] >= gmax - window);

  // ruído de referência: mediana do espectro na faixa
  final slice = db.sublist(lo, hi).toList()..sort();
  final floor = slice[slice.length ~/ 2];

  final hz = _interp(db, k) * binHz;
  return Peak(hz, db[k], db[k] - floor);
}

/// Posição do pico em bins, com interpolação parabólica.
double _interp(Float64List db, int k) {
  if (k <= 0 || k >= db.length - 1) return k.toDouble();
  final a = db[k - 1], b = db[k], c = db[k + 1];
  final den = a - 2 * b + c;
  final p = den.abs() < 1e-12 ? 0.0 : 0.5 * (a - c) / den;
  return k + p.clamp(-0.5, 0.5);
}

/// Mede os modos da pele 2..maxOrder: procura o pico mais forte em ±6%
/// de cada razão teórica da membrana ([membraneModeRatios]).
List<Harmonic> measureHarmonics(
    Float64List db, int sampleRate, int fftSize, Peak fund,
    {int maxOrder = 4}) {
  final binHz = sampleRate / fftSize;
  final out = <Harmonic>[];
  for (var n = 2; n <= maxOrder && n - 2 < membraneModeRatios.length; n++) {
    final target = fund.hz * membraneModeRatios[n - 2];
    final lo = (target * 0.94 / binHz).floor();
    final hi = (target * 1.06 / binHz).ceil();
    if (lo < 1 || hi >= db.length - 1) break;
    var best = lo;
    for (var i = lo; i <= hi; i++) {
      if (db[i] > db[best]) best = i;
    }
    out.add(Harmonic(n, _interp(db, best) * binHz, db[best] - fund.db));
  }
  return out;
}
