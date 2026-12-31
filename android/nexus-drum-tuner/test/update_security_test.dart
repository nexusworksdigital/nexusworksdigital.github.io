import 'package:flutter_test/flutter_test.dart';
import 'package:nexus_drum_tuner/services/updates.dart';

void main() {
  const ok = 'https://github.com/nexusworksdigital/nexusworksdigital.github.io/releases/download/nexus-drum-tuner/NexusDrumTuner-arm64.apk';
  final sha = 'a' * 64;

  test('aceita só APK da Nexus com SHA-256', () {
    expect(isTrustedUpdate(ok, sha), true);
    expect(isTrustedUpdate(ok, null), false);
    expect(isTrustedUpdate(ok, ''), false);
    expect(isTrustedUpdate(ok, 'abc'), false);
    expect(isTrustedUpdate('https://exemplo.com/a.apk', sha), false);
    expect(isTrustedUpdate(ok.replaceFirst('https', 'http'), sha), false);
  });
}
