import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:moovmoney_refonte/services/local_storage_service.dart';

/// Copie unique des anciennes données vers Hive (localStorage).
class MigrationService {
  MigrationService({LocalStorageService? storage})
      : _storage = storage ?? LocalStorageService();

  static const _legacyPinKey = 'legacy_pin_hash';
  static const _legacyVaultKey = 'legacy_credentials';

  final LocalStorageService _storage;
  final _secure = const FlutterSecureStorage();

  Future<void> migrateFromSecureStorageIfNeeded() async {
    final oldPin = await _secure.read(key: 'app_pin_hash');
    final oldVault = await _secure.read(key: 'credentials_vault');
    final oldBiometric = await _secure.read(key: 'biometric_enabled');

    if (oldPin != null && !_storage.contains(_legacyPinKey)) {
      await _storage.writeString(_legacyPinKey, oldPin);
    }
    if (oldVault != null && !_storage.contains(_legacyVaultKey)) {
      await _storage.writeString(_legacyVaultKey, oldVault);
    }
    if (oldBiometric != null && !_storage.contains('biometric_enabled')) {
      await _storage.writeBool('biometric_enabled', oldBiometric == 'true');
    }

    if (oldPin != null || oldVault != null) {
      await _secure.delete(key: 'app_pin_hash');
      await _secure.delete(key: 'credentials_vault');
    }
  }
}
