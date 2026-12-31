import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'store.dart';

/// Produto vitalício na Google Play (cadastrar com este ID no Play Console,
/// em Monetizar › Produtos únicos, preço R$ 45,90).
const proProductId = 'nexus_drum_pro';

/// Dias de teste com tudo liberado. No Android contam da primeira abertura;
/// no iPhone, de quando a pessoa toca em "Começar teste grátis" (a Apple pede
/// que o teste seja um item grátis da loja, o "Teste de 7 dias").
const proTrialDays = 7;

/// Item grátis (R\$ 0) da App Store que inicia o teste no iPhone.
const proTrialProductId = 'nexus_drum_trial';

/// Nexus Drum Tuner Pro: teste grátis de 7 dias + compra única vitalícia.
class ProService extends ChangeNotifier {
  SharedPreferences? _prefs;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  DateTime? trialStart;
  bool owned = false;
  bool storeAvailable = false;
  ProductDetails? product;
  ProductDetails? trialProduct;
  bool busy = false;
  String? message;

  bool get trialActive =>
      trialStart != null &&
      DateTime.now().difference(trialStart!) < const Duration(days: proTrialDays);

  /// Dias restantes do teste (arredondado para cima).
  int get trialDaysLeft {
    final t = trialStart;
    if (t == null) return proTrialDays;
    final hours = proTrialDays * 24 - DateTime.now().difference(t).inHours;
    return hours <= 0 ? 0 : (hours / 24).ceil();
  }

  bool get isPro => owned || trialActive;

  /// No iPhone o teste ainda não começou (mostra "Começar teste grátis").
  bool get canStartTrial => kAppStore && trialStart == null && !owned;

  Future<void> _setTrialStart(DateTime t) async {
    // vale o início mais antigo (reinstalar não reinicia o teste)
    if (trialStart != null && trialStart!.isBefore(t)) return;
    trialStart = t;
    await _prefs?.setString('proTrialStart', t.toIso8601String());
  }

  /// Preço vindo da Play (já na moeda do usuário) ou o padrão.
  String get price => product?.price ?? r'R$ 45,90';

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final p = _prefs!;
    trialStart = DateTime.tryParse(p.getString('proTrialStart') ?? '');
    if (trialStart == null && !kAppStore) {
      trialStart = DateTime.now();
      await p.setString('proTrialStart', trialStart!.toIso8601String());
    }
    owned = p.getBool('proOwned') ?? false;
    notifyListeners();

    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    try {
      final iap = InAppPurchase.instance;
      storeAvailable = await iap.isAvailable();
      if (storeAvailable) {
        _sub = iap.purchaseStream.listen(_onPurchases, onError: (Object e) {
          busy = false;
          message = 'Erro na compra: $e';
          notifyListeners();
        });
        final r = await iap.queryProductDetails({proProductId, proTrialProductId});
        for (final d in r.productDetails) {
          if (d.id == proProductId) product = d;
          if (d.id == proTrialProductId) trialProduct = d;
        }
        // devolve a compra de quem já comprou (outro aparelho, reinstalação).
        // No iPhone isso pede a senha da Apple ID, então lá só acontece
        // quando a pessoa toca em "Restaurar compra".
        if (defaultTargetPlatform == TargetPlatform.android) {
          await iap.restorePurchases();
          await _checkRefund();
        }
      }
    } catch (_) {
      storeAvailable = false;
    }
    notifyListeners();
  }

  /// Android: se a Play respondeu sem erro e não há compra válida (ex.:
  /// reembolso), desliga o Pro. Com erro ou sem internet, nada muda.
  Future<void> _checkRefund() async {
    if (!owned) return;
    final r = await InAppPurchase.instance
        .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>()
        .queryPastPurchases();
    if (r.error != null) return;
    final paid = r.pastPurchases.any((p) =>
        p.productID == proProductId &&
        (p.status == PurchaseStatus.purchased || p.status == PurchaseStatus.restored));
    if (!paid) await _setOwned(false);
  }

  Future<void> _setOwned(bool v) async {
    owned = v;
    await _prefs?.setBool('proOwned', v);
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      if (p.productID == proTrialProductId) {
        await _onTrial(p);
        continue;
      }
      if (p.productID != proProductId) continue;
      switch (p.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          final wasOwned = owned;
          await _setOwned(true);
          busy = false;
          message = p.status == PurchaseStatus.purchased || !wasOwned
              ? 'Pro liberado para sempre. Obrigado por apoiar a Nexus!'
              : null;
        case PurchaseStatus.pending:
          message = kAppStore
              ? 'Pagamento pendente. O Pro é liberado assim que a Apple confirmar.'
              : 'Pagamento pendente. O Pro é liberado assim que o Google confirmar.';
        case PurchaseStatus.error:
          busy = false;
          message = 'A compra não foi concluída. ${p.error?.message ?? ''}'.trim();
        case PurchaseStatus.canceled:
          busy = false;
          message = null;
      }
      // confirma a compra na Play (sem isso o Google estorna em 3 dias)
      if (p.pendingCompletePurchase) {
        await InAppPurchase.instance.completePurchase(p);
      }
    }
    notifyListeners();
  }

  Future<void> _onTrial(PurchaseDetails p) async {
    if (p.status == PurchaseStatus.purchased || p.status == PurchaseStatus.restored) {
      final ms = int.tryParse(p.transactionDate ?? '');
      await _setTrialStart(ms != null ? DateTime.fromMillisecondsSinceEpoch(ms) : DateTime.now());
      busy = false;
      message = p.status == PurchaseStatus.purchased
          ? 'Teste grátis ativado: $proTrialDays dias com tudo liberado.'
          : null;
    } else if (p.status == PurchaseStatus.error || p.status == PurchaseStatus.canceled) {
      busy = false;
      message = p.status == PurchaseStatus.error ? 'Não foi possível iniciar o teste.' : null;
    }
    if (p.pendingCompletePurchase) await InAppPurchase.instance.completePurchase(p);
  }

  /// iPhone: inicia o teste grátis de 7 dias pelo item grátis da App Store.
  Future<void> startTrial() async {
    final prod = trialProduct;
    if (!storeAvailable || prod == null) {
      // sem a loja (ex.: simulador), o teste começa direto no aparelho
      await _setTrialStart(DateTime.now());
      notifyListeners();
      return;
    }
    busy = true;
    message = null;
    notifyListeners();
    try {
      await InAppPurchase.instance
          .buyNonConsumable(purchaseParam: PurchaseParam(productDetails: prod));
    } catch (e) {
      busy = false;
      message = 'Não foi possível iniciar o teste: $e';
      notifyListeners();
    }
  }

  /// Abre a compra da Google Play (ou a página do app na Play, se a loja
  /// não estiver disponível neste aparelho ou nesta versão).
  Future<void> buy() async {
    final prod = product;
    if (!storeAvailable || prod == null) {
      await launchUrl(Uri.parse(storeUrl), mode: LaunchMode.externalApplication);
      return;
    }
    busy = true;
    message = null;
    notifyListeners();
    try {
      await InAppPurchase.instance
          .buyNonConsumable(purchaseParam: PurchaseParam(productDetails: prod));
    } catch (e) {
      busy = false;
      message = 'Não foi possível abrir a compra: $e';
      notifyListeners();
    }
  }

  /// Procura compras feitas com a mesma conta Google.
  Future<void> restore() async {
    if (!storeAvailable) {
      message = 'Para restaurar, use o app instalado pela $storeName.';
      notifyListeners();
      return;
    }
    message = 'Procurando sua compra…';
    notifyListeners();
    await InAppPurchase.instance.restorePurchases();
    await Future<void>.delayed(const Duration(seconds: 4));
    if (message == 'Procurando sua compra…') {
      message = owned ? null : kAppStore
          ? 'Nenhuma compra encontrada nesta Apple ID.'
          : 'Nenhuma compra encontrada nesta conta Google.';
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
