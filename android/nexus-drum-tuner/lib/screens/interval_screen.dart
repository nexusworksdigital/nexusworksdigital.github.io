import 'package:flutter/material.dart';

import '../audio/music.dart';
import '../models/intervals.dart';
import '../state/services.dart';
import '../theme/nexus_theme.dart';
import '../widgets/common.dart';

/// Calculadora de Intervalos: deixa o kit afinado como um instrumento,
/// com distâncias musicais iguais entre os tambores.
class IntervalScreen extends StatefulWidget {
  const IntervalScreen({super.key});

  @override
  State<IntervalScreen> createState() => _IntervalScreenState();
}

class _IntervalScreenState extends State<IntervalScreen> {
  late double _top;
  double _semis = 5;
  bool _snap = true;
  bool _kick = true;

  @override
  void initState() {
    super.initState();
    final chain = melodicChain(app.kit);
    _top = chain.isEmpty ? 220 : chain.first.targetHz;
  }

  @override
  Widget build(BuildContext context) {
    final st = app.settings;
    final plan = planIntervals(app.kit,
        topHz: _top, semitones: _semis, snap: _snap, includeKick: _kick, a4: st.a4);
    String note(double hz) => noteFromFreq(hz, a4: st.a4, notation: st.notation).label;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: NX.bg,
        title: Text('Calculadora de Intervalos', style: NX.sora(17)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
            'Afine os toms e surdos com a mesma distância musical entre eles. '
            'Assim o kit soa como um instrumento só nas viradas.',
            style: NX.inter(12.5, c: NX.metal),
          ),
          const SizedBox(height: 12),
          const SectionLabel('Sugestões por estilo'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final s in IntervalStyle.all)
              ActionChip(
                label: Text(s.name),
                backgroundColor: NX.card,
                side: BorderSide(color: NX.border),
                onPressed: () => setState(() {
                  _top = s.topHz;
                  _semis = s.semitones;
                }),
              ),
          ]),
          const SizedBox(height: 14),
          const SectionLabel('Tom mais agudo'),
          NxCard(
            child: Row(children: [
              IconButton(
                icon: const Icon(Icons.remove),
                color: NX.white,
                onPressed: () => setState(() => _top = shiftSemitones(_top, -1)),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    final t = await askText(context, 'Tom mais agudo',
                        initial: _top.toStringAsFixed(1), number: true, suffix: 'Hz');
                    final v = double.tryParse((t ?? '').replaceAll(',', '.'));
                    if (v != null && v > 40 && v < 1000) setState(() => _top = v);
                  },
                  child: Column(children: [
                    Text('${st.hz(_top)} Hz', style: NX.sora(26, w: FontWeight.w700)),
                    Text(note(_top), style: NX.inter(14, w: FontWeight.w700, c: NX.accent)),
                  ]),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add),
                color: NX.white,
                onPressed: () => setState(() => _top = shiftSemitones(_top, 1)),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          const SectionLabel('Intervalo entre tambores'),
          Segmented<double>(
            value: _semis,
            height: 38,
            onChanged: (v) => setState(() => _semis = v),
            items: [for (final i in DrumInterval.all) (i.semitones, i.short, null)],
          ),
          const SizedBox(height: 4),
          Text(DrumInterval.all.firstWhere((i) => i.semitones == _semis).label,
              style: NX.inter(12, c: NX.metal)),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _snap,
            activeColor: NX.accent,
            title: Text('Ajustar às notas musicais', style: NX.inter(13.5, c: NX.white)),
            subtitle: Text('Cada tambor fica numa nota exata (combina com o tom das músicas).',
                style: NX.inter(11.5, c: NX.metal)),
            onChanged: (v) => setState(() => _snap = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _kick,
            activeColor: NX.accent,
            title: Text('Incluir o bumbo', style: NX.inter(13.5, c: NX.white)),
            subtitle: Text('Uma quinta abaixo do surdo mais grave.', style: NX.inter(11.5, c: NX.metal)),
            onChanged: (v) => setState(() => _kick = v),
          ),
          const SizedBox(height: 6),
          const SectionLabel('Resultado'),
          if (plan.isEmpty)
            NxCard(
              child: Text('Seu kit não tem toms ou surdos. Adicione na aba Kit.',
                  style: NX.inter(12.5, c: NX.metal)),
            )
          else
            NxCard(
              child: Column(children: [
                for (final e in plan.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(children: [
                      Expanded(
                        child: Text(app.drumName(e.key), style: NX.inter(13.5, w: FontWeight.w600, c: NX.white)),
                      ),
                      Text('${st.hz(e.key.targetHz)} → ', style: NX.inter(12, c: NX.metal)),
                      Text('${st.hz(e.value)} Hz', style: NX.inter(13.5, w: FontWeight.w700, c: NX.white)),
                      SizedBox(
                        width: 44,
                        child: Text(note(e.value),
                            textAlign: TextAlign.right, style: NX.inter(13, w: FontWeight.w700, c: NX.accent)),
                      ),
                    ]),
                  ),
              ]),
            ),
          const SizedBox(height: 6),
          Text('A caixa e a percussão não mudam: ajuste pelo seu gosto.',
              style: NX.inter(11.5, c: NX.dim)),
          const SizedBox(height: 14),
          PrimaryButton(
            label: 'Aplicar ao kit',
            icon: Icons.check,
            onPressed: plan.isEmpty
                ? null
                : () async {
                    final ok = await confirm(context, 'Aplicar ao kit?',
                        'Os alvos de ${plan.length} tambores serão trocados pelos novos valores.');
                    if (!ok) return;
                    app.applyTargets(plan);
                    if (context.mounted) {
                      toast(context, 'Alvos atualizados. Agora é só afinar cada tambor no Tuner.');
                      Navigator.pop(context);
                    }
                  },
          ),
        ],
      ),
    );
  }
}

/// Abre a calculadora.
void openIntervals(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const IntervalScreen()));

