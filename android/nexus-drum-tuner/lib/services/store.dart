/// `true` na versão da Google Play (compilada com
/// `--dart-define=PLAY_STORE=true`). Nela o app não baixa nem instala
/// atualizações sozinho: quem atualiza é a própria Play Store.
const bool kPlayStore = bool.fromEnvironment('PLAY_STORE');

/// Página do app na Google Play.
const String playStoreUrl =
    'https://play.google.com/store/apps/details?id=com.nexusworksdigital.nexus_drum_tuner';
