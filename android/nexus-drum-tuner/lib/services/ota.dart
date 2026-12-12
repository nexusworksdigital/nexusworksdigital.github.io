// Atualização automática (APK do site). Na versão da Google Play, o
// workflow troca este arquivo por ota_play.dart e remove o pacote
// ota_update, porque a Play não permite que o app se instale sozinho.
import 'package:ota_update/ota_update.dart';

/// Evento do download: [status] em texto (ex.: DOWNLOADING) e [value].
typedef OtaProgress = ({String status, String? value});

Future<String> otaAbi() async => '${await OtaUpdate().getAbi()}';

Stream<OtaProgress> otaExecute(String url, String fileName, String? sha256) =>
    OtaUpdate()
        .execute(url, destinationFilename: fileName, sha256checksum: sha256)
        .map((e) => (status: e.status.toString().toUpperCase(), value: e.value));
