import 'package:flutter_test/flutter_test.dart';
import 'package:nexus_drum_tuner/services/updates.dart';

void main() {
  group('compareVersions', () {
    test('versão maior', () {
      expect(compareVersions('1.5.0', '1.4.0'), 1);
      expect(compareVersions('1.10.0', '1.9.9'), 1);
      expect(compareVersions('2.0', '1.9.9'), 1);
    });
    test('versão igual (ignora o número do build)', () {
      expect(compareVersions('1.4.0', '1.4.0'), 0);
      expect(compareVersions('1.4.0+12', '1.4.0'), 0);
      expect(compareVersions('1.4', '1.4.0'), 0);
    });
    test('versão menor', () {
      expect(compareVersions('1.3.9', '1.4.0'), -1);
    });
  });
}
