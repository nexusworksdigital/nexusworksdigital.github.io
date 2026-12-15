/// `true` na versão da Google Play (compilada com
/// `--dart-define=PLAY_STORE=true`). Nela o app não baixa nem instala
/// atualizações sozinho: quem atualiza é a própria Play Store.
const bool kPlayStore = bool.fromEnvironment('PLAY_STORE');

/// `true` na versão da App Store (iPhone/iPad), compilada com
/// `--dart-define=APP_STORE=true`. Quem atualiza é a App Store.
const bool kAppStore = bool.fromEnvironment('APP_STORE');

/// Versão distribuída por uma loja (Play ou App Store).
const bool kStoreBuild = kPlayStore || kAppStore;

/// Página do app na Google Play.
const String playStoreUrl =
    'https://play.google.com/store/apps/details?id=com.nexusworksdigital.nexus_drum_tuner';

/// ID numérico do app na App Store (aparece em App Store Connect › Informações
/// do app › ID da Apple). Passado na compilação com
/// `--dart-define=APP_STORE_ID=...`; sem ele, abre a busca da App Store.
const String _appStoreId = String.fromEnvironment('APP_STORE_ID');

/// Página do app na App Store.
const String appStoreUrl = _appStoreId == ''
    ? 'https://apps.apple.com/br/search?term=Nexus%20Drum%20Tuner'
    : 'https://apps.apple.com/br/app/id$_appStoreId';

/// Página do app na loja desta versão.
const String storeUrl = kAppStore ? appStoreUrl : playStoreUrl;

/// Nome da loja desta versão, para os textos.
const String storeName = kAppStore ? 'App Store' : 'Google Play';
