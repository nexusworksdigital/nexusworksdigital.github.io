import 'package:flutter/foundation.dart';

/// O app é distribuído só pelas lojas oficiais: Google Play (Android) e
/// App Store (iPhone/iPad). Ele não baixa nem instala atualizações sozinho:
/// quem atualiza é a loja.

/// Pacote do app na Google Play.
const String androidPackage = 'com.nexusworksdigital.nexus_drum_tuner';

/// Bundle ID do app na App Store (o mesmo cadastrado no App Store Connect).
const String iosBundleId = 'com.nexusworksdigital.nexusdrumtuner';

/// Página do app na Google Play.
const String playStoreUrl = 'https://play.google.com/store/apps/details?id=$androidPackage';

/// "ID da Apple" do app (App Store Connect › Informações do app). O workflow
/// do iPhone passa com --dart-define=APP_STORE_ID=… quando o segredo existe.
/// Sem ele, o app usa o endereço que a própria App Store informar.
const String appStoreId = String.fromEnvironment('APP_STORE_ID');

/// Página do site (último recurso, quando a loja não responde).
const String siteUrl = 'https://nexusworksdigital.com.br/nexus-drum-tuner/';

bool get isIOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

/// "App Store" no iPhone, "Google Play" no Android.
String get storeName => isIOS ? 'App Store' : 'Google Play';

/// Dona da conta usada na loja ("Apple" ou "Google").
String get storeAccount => isIOS ? 'Apple' : 'Google';

/// Página do app na loja deste aparelho.
String storeUrl({String? appStoreLookupUrl}) {
  if (!isIOS) return playStoreUrl;
  if (appStoreId.isNotEmpty) return 'https://apps.apple.com/app/id$appStoreId';
  return appStoreLookupUrl ?? siteUrl;
}
