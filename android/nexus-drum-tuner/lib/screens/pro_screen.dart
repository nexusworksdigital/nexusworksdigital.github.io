import 'package:flutter/material.dart';

import '../services/pro.dart';
import '../services/store.dart';
import '../state/services.dart';
import '../theme/nexus_theme.dart';
import '../widgets/common.dart';
import '../widgets/nexus_logo.dart';

/// O que o Pro libera (mostrado na tela de compra).
const proFeatures = [
  (Icons.blur_circular, 'Afinação parafuso a parafuso', 'Mapa de Lugs com ordem em estrela e vibração a cada parafuso'),
  (Icons.calculate_outlined, 'Calculadora de Intervalos', 'Toms e surdos em escala musical, com sugestões por estilo'),
  (Icons.swap_vert, 'Pele de cima e de baixo', 'Relação entre batedor e resposta e o efeito no som'),
  (Icons.album_outlined, 'Kit completo', 'Tambores ilimitados, medidas, marcas e peles'),
  (Icons.library_music_outlined, 'Presets por estilo', 'Rock, Metal, Pop, Forró, Sertanejo e Samba, salvos e editáveis'),
  (Icons.music_note, 'Percussão brasileira', 'Surdo de samba, repique, timbal, conga, bongô e rototom'),
  (Icons.bar_chart, 'Analisador profissional', 'Espectro, cascata, espectrograma e modos da pele'),
  (Icons.compare_arrows, 'Antes & Depois e Drum Balance', 'Histórico de medições e comparação do kit inteiro'),
];

/// Tela de compra do Nexus Drum Tuner Pro.
class ProScreen extends StatelessWidget {
  const ProScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: pro,
      builder: (context, _) => Scaffold(
        appBar: AppBar(backgroundColor: NX.bg),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          children: [
            const Center(child: NexusMark(size: 56)),
            const SizedBox(height: 10),
            Text('Nexus Drum Tuner Pro',
                textAlign: TextAlign.center, style: NX.sora(24, w: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(
              pro.owned
                  ? 'Você já tem o Pro. Obrigado!'
                  : pro.canStartTrial
                      ? 'Experimente tudo grátis por $proTrialDays dias'
                      : pro.trialActive
                      ? 'Teste grátis: ${pro.trialDaysLeft} ${pro.trialDaysLeft == 1 ? 'dia restante' : 'dias restantes'}'
                      : 'Seu teste grátis de $proTrialDays dias terminou',
              textAlign: TextAlign.center,
              style: NX.inter(14, w: FontWeight.w600, c: pro.owned || pro.trialActive || pro.canStartTrial ? NX.ok : NX.warn),
            ),
            const SizedBox(height: 18),
            for (final f in proFeatures)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(f.$1, color: NX.accent, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(f.$2, style: NX.inter(14.5, w: FontWeight.w700, c: NX.white)),
                      Text(f.$3, style: NX.inter(12.5, c: NX.metal)),
                    ]),
                  ),
                ]),
              ),
            const SizedBox(height: 4),
            Text('O afinador básico (leitura em Hz e nota) continua grátis para sempre.',
                textAlign: TextAlign.center, style: NX.inter(12, c: NX.dim)),
            const SizedBox(height: 18),
            if (pro.canStartTrial) ...[
              PrimaryButton(
                label: pro.busy ? 'Abrindo a $storeName…' : 'Começar teste grátis de $proTrialDays dias',
                icon: Icons.timer_outlined,
                height: 54,
                onPressed: pro.busy ? null : pro.startTrial,
              ),
              const SizedBox(height: 6),
              Text(
                  'O teste é grátis e não renova nem cobra nada. Depois de $proTrialDays dias, os recursos acima '
                  'ficam bloqueados e podem ser liberados para sempre com um pagamento único de ${pro.price}.',
                  textAlign: TextAlign.center,
                  style: NX.inter(12, c: NX.metal)),
              const SizedBox(height: 14),
            ],
            if (!pro.owned) ...[
              PrimaryButton(
                label: pro.busy ? 'Abrindo a $storeName…' : 'Liberar para sempre · ${pro.price}',
                icon: Icons.workspace_premium_outlined,
                height: 54,
                onPressed: pro.busy ? null : pro.buy,
              ),
              const SizedBox(height: 6),
              Text('Pagamento único pela $storeName. Sem assinatura, sem anúncios.',
                  textAlign: TextAlign.center, style: NX.inter(12, c: NX.metal)),
              const SizedBox(height: 10),
              TextButton(
                onPressed: pro.restore,
                child: Text('Já comprei: restaurar compra', style: NX.inter(13, c: NX.silver)),
              ),
            ],
            if (pro.message != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(pro.message!, textAlign: TextAlign.center, style: NX.inter(13, c: NX.white)),
              ),
          ],
        ),
      ),
    );
  }
}

void openPro(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProScreen()));

/// Abre [action] se o Pro estiver ativo; senão mostra a tela de compra.
void ifPro(BuildContext context, VoidCallback action) => pro.isPro ? action() : openPro(context);

/// Ocupa o lugar de uma aba Pro quando o teste acabou.
class ProLocked extends StatelessWidget {
  final String title;
  final String text;
  const ProLocked({super.key, required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        const NexusHeader(),
        const SizedBox(height: 40),
        Icon(Icons.lock_outline, size: 56, color: NX.accent),
        const SizedBox(height: 12),
        Text(title, textAlign: TextAlign.center, style: NX.sora(20, w: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(text, textAlign: TextAlign.center, style: NX.inter(13.5, c: NX.metal)),
        const SizedBox(height: 22),
        PrimaryButton(
          label: pro.canStartTrial ? 'Testar grátis por $proTrialDays dias' : 'Conhecer o Pro · ${pro.price}',
          icon: Icons.workspace_premium_outlined,
          onPressed: () => openPro(context),
        ),
        const SizedBox(height: 10),
        Text('Pagamento único. O afinador básico continua grátis.',
            textAlign: TextAlign.center, style: NX.inter(12, c: NX.dim)),
      ],
    );
  }
}

/// Faixa no Tuner: dias de teste ou convite para o Pro.
class ProBanner extends StatelessWidget {
  const ProBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: pro,
      builder: (context, _) {
        if (pro.owned) return const SizedBox.shrink();
        final text = pro.canStartTrial
            ? 'Teste o Pro grátis por $proTrialDays dias'
            : pro.trialActive
            ? 'Pro grátis por mais ${pro.trialDaysLeft} ${pro.trialDaysLeft == 1 ? 'dia' : 'dias'}'
            : 'Desbloqueie Lugs, kits, presets e mais';
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => openPro(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: NX.accent.withOpacity(0.6)),
                color: NX.accent.withOpacity(0.08),
              ),
              child: Row(children: [
                Icon(Icons.workspace_premium_outlined, color: NX.accent, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(text, style: NX.inter(12.5, w: FontWeight.w600, c: NX.white))),
                Text('Pro ${pro.price}', style: NX.inter(12.5, w: FontWeight.w700, c: NX.accent)),
              ]),
            ),
          ),
        );
      },
    );
  }
}
