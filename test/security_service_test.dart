import 'package:flutter_test/flutter_test.dart';
import 'package:my_quran/app/services/security_service.dart';

void main() {
  group('SecurityReport', () {
    SecurityReport fromMap(Map<String, Object?> map) =>
        SecurityReport.fromMap(map);

    test('a clean report has no threats', () {
      final report = fromMap({
        'signatureValid': true,
        'frida': false,
        'rooted': false,
        'debugger': false,
        'emulator': false,
      });
      expect(report.hasCriticalThreat, isFalse);
      expect(report.hasEnvironmentWarning, isFalse);
      expect(report.threats, isEmpty);
    });

    test('a bad signature is a critical threat', () {
      final report = fromMap({
        'signatureValid': false,
        'frida': false,
        'rooted': false,
        'debugger': false,
        'emulator': false,
      });
      expect(report.hasCriticalThreat, isTrue);
      expect(report.threats, contains(SecurityThreat.signature));
    });

    test('Frida and debugger are critical', () {
      expect(
        fromMap({
          'signatureValid': true,
          'frida': true,
          'rooted': false,
          'debugger': false,
          'emulator': false,
        }).hasCriticalThreat,
        isTrue,
      );
      expect(
        fromMap({
          'signatureValid': true,
          'frida': false,
          'rooted': false,
          'debugger': true,
          'emulator': false,
        }).hasCriticalThreat,
        isTrue,
      );
    });

    test('root and emulator are warnings, not critical', () {
      final report = fromMap({
        'signatureValid': true,
        'frida': false,
        'rooted': true,
        'debugger': false,
        'emulator': true,
      });
      expect(report.hasCriticalThreat, isFalse);
      expect(report.hasEnvironmentWarning, isTrue);
      expect(report.threats, [SecurityThreat.root, SecurityThreat.emulator]);
    });

    test('a missing signature flag is treated as valid', () {
      final report = fromMap({'frida': false});
      expect(report.signatureValid, isTrue);
      expect(report.hasCriticalThreat, isFalse);
    });

    test('the safe constant is clean', () {
      expect(SecurityReport.safe.hasCriticalThreat, isFalse);
      expect(SecurityReport.safe.threats, isEmpty);
    });
  });
}
