/// Ordem de aperto dos parafusos.
///
/// Em estrela (cruzada): cada parafuso é seguido pelo oposto, e os pares
/// vão se espalhando pela pele, como os técnicos fazem para assentar a pele
/// por igual. Ex.: 8 parafusos → 1, 5, 3, 7, 2, 6, 4, 8.
/// Em sentido horário: 1, 2, 3…
List<int> lugOrder(int n, {bool star = true}) {
  if (n <= 0) return const [];
  if (!star || n < 4) return [for (var i = 0; i < n; i++) i];
  if (n.isOdd) {
    // pentagrama: pula um parafuso a cada passo (passo 2 cobre todos)
    return [for (var i = 0; i < n; i++) (i * 2) % n];
  }
  final half = n ~/ 2;
  final firstHalf = [
    for (var i = 0; i < half; i += 2) i,
    for (var i = 1; i < half; i += 2) i,
  ];
  return [for (final i in firstHalf) ...[i, i + half]];
}

/// Próximo parafuso depois de [current] na ordem escolhida.
int nextLug(int current, int n, {bool star = true}) {
  final o = lugOrder(n, star: star);
  if (o.isEmpty) return 0;
  final i = o.indexOf(current);
  return o[(i < 0 ? 0 : i + 1) % n];
}

/// Posição (1, 2, 3…) de [lug] na ordem — para mostrar no mapa.
int lugStep(int lug, int n, {bool star = true}) =>
    lugOrder(n, star: star).indexOf(lug) + 1;
