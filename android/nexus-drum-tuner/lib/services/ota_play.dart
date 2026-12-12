// Versão da Google Play: sem atualização automática (a Play atualiza o app).
// O workflow copia este arquivo por cima de ota.dart na compilação da Play.

/// Evento do download: [status] em texto (ex.: DOWNLOADING) e [value].
typedef OtaProgress = ({String status, String? value});

Future<String> otaAbi() async => 'arm64-v8a';

Stream<OtaProgress> otaExecute(String url, String fileName, String? sha256) =>
    const Stream.empty();
