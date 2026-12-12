import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A concrete tamper signal reported by the native security guard.
enum SecurityThreat {
  /// The APK was signed with an unexpected certificate (repackaged build).
  signature,

  /// A Frida instrumentation agent was found.
  frida,

  /// A debugger is attached to the process.
  debugger,

  /// The device is rooted.
  root,

  /// The app is running on an emulator.
  emulator,
}

/// The outcome of the native tamper checks.
@immutable
class SecurityReport {
  const SecurityReport({
    required this.signatureValid,
    required this.frida,
    required this.rooted,
    required this.debugger,
    required this.emulator,
  });

  factory SecurityReport.fromMap(Map<Object?, Object?> map) {
    bool read(String key) => map[key] == true;
    return SecurityReport(
      signatureValid:
          !map.containsKey('signatureValid') || read('signatureValid'),
      frida: read('frida'),
      rooted: read('rooted'),
      debugger: read('debugger'),
      emulator: read('emulator'),
    );
  }

  /// A neutral report used when the platform checks are unavailable.
  static const SecurityReport safe = SecurityReport(
    signatureValid: true,
    frida: false,
    rooted: false,
    debugger: false,
    emulator: false,
  );

  final bool signatureValid;
  final bool frida;
  final bool rooted;
  final bool debugger;
  final bool emulator;

  /// Threats that make the build unsafe to run: a re-signed/patchable APK,
  /// active instrumentation, or an attached debugger.
  bool get hasCriticalThreat => !signatureValid || frida || debugger;

  /// Signals that are worth surfacing but do not block a legitimate user.
  bool get hasEnvironmentWarning => rooted || emulator;

  List<SecurityThreat> get threats => [
    if (!signatureValid) SecurityThreat.signature,
    if (frida) SecurityThreat.frida,
    if (debugger) SecurityThreat.debugger,
    if (rooted) SecurityThreat.root,
    if (emulator) SecurityThreat.emulator,
  ];
}

/// Bridges the native tamper-detection checks.
class SecurityService {
  const SecurityService();

  static const MethodChannel _channel = MethodChannel(
    'com.quran.techcsl/system',
  );

  /// Whether the current platform implements the native checks.
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Runs the checks and returns the report, or [SecurityReport.safe] when the
  /// platform is unavailable.
  Future<SecurityReport> report() async {
    if (!isSupported) return SecurityReport.safe;
    try {
      final result = await _channel.invokeMethod<Map<Object?, Object?>>(
        'securityReport',
      );
      if (result == null) return SecurityReport.safe;
      return SecurityReport.fromMap(result);
    } catch (_) {
      return SecurityReport.safe;
    }
  }
}
