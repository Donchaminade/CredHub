import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class DeviceAuthResult {
  const DeviceAuthResult({required this.success, this.errorCode, this.message});

  final bool success;
  final String? errorCode;
  final String? message;
}

class AuthService {
  AuthService({LocalAuthentication? localAuth})
      : _localAuth = localAuth ?? LocalAuthentication();

  final LocalAuthentication _localAuth;

  Future<bool> canUseDeviceLock() async {
    try {
      if (!await _localAuth.isDeviceSupported()) return false;
      // Appareil avec empreinte / Face ID
      if (await _localAuth.canCheckBiometrics) return true;
      // Schéma ou PIN système (sans capteur biométrique)
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<String> deviceLockLabel() async {
    try {
      final types = await _localAuth.getAvailableBiometrics();
      if (types.contains(BiometricType.face)) return 'Face ID';
      if (types.contains(BiometricType.fingerprint) ||
          types.contains(BiometricType.strong) ||
          types.contains(BiometricType.weak)) {
        return 'Empreinte';
      }
      return 'Schéma ou code du téléphone';
    } on PlatformException {
      return 'Verrouillage du téléphone';
    }
  }

  Future<DeviceAuthResult> authenticateWithDeviceLock({String? reason}) async {
    try {
      final ok = await _localAuth.authenticate(
        localizedReason: reason ??
            'Validez avec le mode de verrouillage de votre téléphone',
        options: const AuthenticationOptions(
          stickyAuth: false,
          biometricOnly: false,
          useErrorDialogs: true,
          sensitiveTransaction: false,
        ),
      );
      if (ok) return const DeviceAuthResult(success: true);
      return const DeviceAuthResult(
        success: false,
        errorCode: 'cancelled',
        message: 'Validation annulée. Réessayez ou gardez le code CredHub.',
      );
    } on PlatformException catch (e) {
      return DeviceAuthResult(
        success: false,
        errorCode: e.code,
        message: _messageForCode(e.code, e.message),
      );
    } catch (e) {
      return DeviceAuthResult(
        success: false,
        message: 'Erreur inattendue : $e',
      );
    }
  }

  String _messageForCode(String code, String? detail) {
    switch (code) {
      case 'NotAvailable':
      case 'NotEnrolled':
        return 'Aucun verrouillage configuré sur le téléphone (schéma, PIN ou empreinte).';
      case 'PasscodeNotSet':
        return 'Configurez un schéma, PIN ou empreinte dans les réglages Android.';
      case 'LockedOut':
      case 'PermanentlyLockedOut':
        return 'Trop de tentatives. Réessayez dans quelques instants.';
      case 'no_fragment_activity':
        return 'Configuration Android incorrecte. Réinstallez l\'application.';
      case 'auth_in_progress':
        return 'Une authentification est déjà en cours.';
      default:
        return detail?.isNotEmpty == true
            ? detail!
            : 'Impossible d\'activer le verrouillage du téléphone.';
    }
  }
}
