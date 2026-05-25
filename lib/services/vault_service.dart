import 'dart:typed_data';

import 'package:moovmoney_refonte/models/credential.dart';
import 'package:moovmoney_refonte/services/crypto_service.dart';
import 'package:moovmoney_refonte/services/local_storage_service.dart';
import 'package:moovmoney_refonte/services/migration_service.dart';
import 'package:uuid/uuid.dart';

class VaultService {
  VaultService({LocalStorageService? storage}) {
    _storage = storage ?? LocalStorageService();
    _migration = MigrationService(storage: _storage);
  }

  late final LocalStorageService _storage;
  late final MigrationService _migration;
  static const _pinSaltKey = 'pin_salt';
  static const _recoverySaltKey = 'recovery_salt';
  static const _pinWrapKey = 'pin_wrapped_master';
  static const _recoveryWrapKey = 'recovery_wrapped_master';
  static const _vaultKey = 'vault_encrypted';
  static const _biometricKey = 'biometric_enabled';
  static const _legacyPinKey = 'legacy_pin_hash';
  static const _legacyVaultKey = 'legacy_credentials';
  static const _emergencySaltKey = 'emergency_salt';
  static const _emergencyWrapKey = 'emergency_wrapped_master';

  final _uuid = const Uuid();

  Uint8List? _masterKey;
  List<Credential>? _legacyCache;
  bool pendingLegacyMigration = false;

  bool get isUnlocked => _masterKey != null;

  bool get hasCachedMasterKey => _masterKey != null;

  LocalStorageService get storage => _storage;

  Future<void> init() async {
    await _storage.init();
    await _migration.migrateFromSecureStorageIfNeeded();
  }

  bool isConfigured() =>
      _storage.contains(_pinWrapKey) && _storage.contains(_recoveryWrapKey);

  bool hasLegacyData() => _storage.contains(_legacyPinKey);

  bool hasEmergencyBackup() => _storage.contains(_emergencyWrapKey);

  bool isBiometricEnabled() => _storage.readBool(_biometricKey) ?? false;

  Future<void> setBiometricEnabled(bool enabled) async {
    await _storage.writeBool(_biometricKey, enabled);
  }

  Future<void> setupVault({
    required String pin,
    required String recoveryPhrase,
    List<Credential>? initialCredentials,
    int? emergencySum,
  }) async {
    final credentials = initialCredentials ?? await _readCredentialsUnsafe();
    final masterKey = CryptoService.generateMasterKey();
    final pinSalt = CryptoService.generateSalt();
    final recoverySalt = CryptoService.generateSalt();

    await _persistVault(credentials, masterKey);
    await _storage.writeString(_pinSaltKey, CryptoService.encodeSalt(pinSalt));
    await _storage.writeString(_recoverySaltKey, CryptoService.encodeSalt(recoverySalt));
    await _storage.writeString(
      _pinWrapKey,
      CryptoService.wrapSecret(masterKey, pin, pinSalt),
    );
    await _storage.writeString(
      _recoveryWrapKey,
      CryptoService.wrapSecret(masterKey, recoveryPhrase.trim(), recoverySalt),
    );

    await _clearLegacyStorage();
    _masterKey = masterKey;
    _legacyCache = null;
    pendingLegacyMigration = false;

    if (emergencySum != null) {
      await setupEmergencyBackup(emergencySum);
    }
  }

  /// Enregistre un 2e facteur gratuit : somme de deux nombres secrets choisis par l'utilisateur.
  Future<void> setupEmergencyBackup(int secretSum) async {
    _ensureUnlocked();
    final salt = CryptoService.generateSalt();
    await _storage.writeString(_emergencySaltKey, CryptoService.encodeSalt(salt));
    await _storage.writeString(
      _emergencyWrapKey,
      CryptoService.wrapSecret(_masterKey!, _emergencySecret(secretSum), salt),
    );
  }

  /// Déverrouille via la somme des deux nombres secrets (sans PIN ni phrase).
  Future<bool> unlockWithEmergencySum(int sum) async {
    final masterKey = _unwrapWithEmergencySum(sum);
    if (masterKey == null) return false;
    _masterKey = masterKey;
    pendingLegacyMigration = false;
    _legacyCache = null;
    return true;
  }

  Future<void> completeEmergencyRecovery({
    required int verifiedSum,
    required String newPin,
    required String newRecoveryPhrase,
    required int newEmergencySum,
  }) async {
    if (_masterKey == null) {
      final key = _unwrapWithEmergencySum(verifiedSum);
      if (key == null) throw StateError('Somme incorrecte');
      _masterKey = key;
    }
    final credentials = await getAll();
    await setupVault(
      pin: newPin,
      recoveryPhrase: newRecoveryPhrase,
      initialCredentials: credentials,
      emergencySum: newEmergencySum,
    );
  }

  Future<bool> unlockWithPin(String pin) async {
    if (isConfigured()) {
      final masterKey = _unwrapWithPin(pin);
      if (masterKey == null) return false;
      _masterKey = masterKey;
      pendingLegacyMigration = false;
      _legacyCache = null;
      return true;
    }
    return _unlockLegacy(pin);
  }

  Future<bool> resetPinWithRecovery({
    required String recoveryPhrase,
    required String newPin,
  }) async {
    final masterKey = _unwrapWithRecovery(recoveryPhrase.trim());
    if (masterKey == null) return false;

    final pinSalt = CryptoService.generateSalt();
    await _storage.writeString(_pinSaltKey, CryptoService.encodeSalt(pinSalt));
    await _storage.writeString(
      _pinWrapKey,
      CryptoService.wrapSecret(masterKey, newPin, pinSalt),
    );

    _masterKey = masterKey;
    pendingLegacyMigration = false;
    _legacyCache = null;
    return true;
  }

  Future<bool> changePin({
    required String currentPin,
    required String newPin,
  }) async {
    final masterKey = _unwrapWithPin(currentPin);
    if (masterKey == null) return false;

    final pinSalt = CryptoService.generateSalt();
    await _storage.writeString(_pinSaltKey, CryptoService.encodeSalt(pinSalt));
    await _storage.writeString(
      _pinWrapKey,
      CryptoService.wrapSecret(masterKey, newPin, pinSalt),
    );
    _masterKey = masterKey;
    return true;
  }

  Future<bool> updateRecoveryPhrase({
    required String currentRecoveryPhrase,
    required String newRecoveryPhrase,
  }) async {
    if (_masterKey == null) return false;

    final current = _unwrapWithRecovery(currentRecoveryPhrase.trim());
    if (current == null) return false;

    final recoverySalt = CryptoService.generateSalt();
    await _storage.writeString(_recoverySaltKey, CryptoService.encodeSalt(recoverySalt));
    await _storage.writeString(
      _recoveryWrapKey,
      CryptoService.wrapSecret(_masterKey!, newRecoveryPhrase.trim(), recoverySalt),
    );
    return true;
  }

  void lock() {
    _masterKey = null;
    _legacyCache = null;
  }

  Future<List<Credential>> getAll() async {
    if (_legacyCache != null) return List.from(_legacyCache!);
    _ensureUnlocked();
    final encrypted = _storage.readString(_vaultKey);
    if (encrypted == null) return [];
    final json = CryptoService.decryptData(encrypted, _masterKey!);
    if (json == null) return [];
    return Credential.decodeList(json);
  }

  Future<void> saveAll(List<Credential> credentials) async {
    if (_legacyCache != null) {
      _legacyCache = List.from(credentials);
      return;
    }
    _ensureUnlocked();
    await _persistVault(credentials, _masterKey!);
  }

  Future<Credential> add(Credential draft) async {
    final now = DateTime.now();
    final credential = Credential(
      id: _uuid.v4(),
      projectName: draft.projectName,
      email: draft.email,
      password: draft.password,
      url: draft.url,
      username: draft.username,
      storageFolder: draft.storageFolder,
      notes: draft.notes,
      platform: draft.platform,
      createdAt: now,
      updatedAt: now,
      tags: draft.tags,
    );
    final all = await getAll();
    all.insert(0, credential);
    await saveAll(all);
    return credential;
  }

  Future<void> update(Credential credential) async {
    final all = await getAll();
    final index = all.indexWhere((c) => c.id == credential.id);
    if (index == -1) return;
    all[index] = credential.copyWith(updatedAt: DateTime.now());
    await saveAll(all);
  }

  Future<void> delete(String id) async {
    final all = await getAll();
    all.removeWhere((c) => c.id == id);
    await saveAll(all);
  }

  Future<bool> _unlockLegacy(String pin) async {
    final legacyHash = _storage.readString(_legacyPinKey);
    if (legacyHash == null || _hashPin(pin) != legacyHash) return false;

    final legacyVault = _storage.readString(_legacyVaultKey);
    _legacyCache = legacyVault != null ? Credential.decodeList(legacyVault) : [];
    _masterKey = CryptoService.generateMasterKey();
    pendingLegacyMigration = true;
    return true;
  }

  Future<List<Credential>> _readCredentialsUnsafe() async {
    if (_legacyCache != null) return List.from(_legacyCache!);
    if (_masterKey == null) return [];
    final encrypted = _storage.readString(_vaultKey);
    if (encrypted == null) return [];
    final json = CryptoService.decryptData(encrypted, _masterKey!);
    if (json == null) return [];
    return Credential.decodeList(json);
  }

  Uint8List? _unwrapWithPin(String pin) {
    final wrapped = _storage.readString(_pinWrapKey);
    final saltEncoded = _storage.readString(_pinSaltKey);
    if (wrapped == null || saltEncoded == null) return null;
    return CryptoService.unwrapSecret(
      wrapped,
      pin,
      CryptoService.decodeSalt(saltEncoded),
    );
  }

  Uint8List? _unwrapWithRecovery(String recoveryPhrase) {
    final wrapped = _storage.readString(_recoveryWrapKey);
    final saltEncoded = _storage.readString(_recoverySaltKey);
    if (wrapped == null || saltEncoded == null) return null;
    return CryptoService.unwrapSecret(
      wrapped,
      recoveryPhrase,
      CryptoService.decodeSalt(saltEncoded),
    );
  }

  Uint8List? _unwrapWithEmergencySum(int sum) {
    final wrapped = _storage.readString(_emergencyWrapKey);
    final saltEncoded = _storage.readString(_emergencySaltKey);
    if (wrapped == null || saltEncoded == null) return null;
    return CryptoService.unwrapSecret(
      wrapped,
      _emergencySecret(sum),
      CryptoService.decodeSalt(saltEncoded),
    );
  }

  static String _emergencySecret(int sum) => 'credhub_emergency_v1:$sum';

  Future<void> _persistVault(List<Credential> credentials, Uint8List masterKey) async {
    final encrypted = CryptoService.encryptData(
      Credential.encodeList(credentials),
      masterKey,
    );
    await _storage.writeString(_vaultKey, encrypted);
  }

  void _ensureUnlocked() {
    if (_masterKey == null) {
      throw StateError('Vault verrouillé');
    }
  }

  Future<void> _clearLegacyStorage() async {
    await _storage.delete(_legacyPinKey);
    await _storage.delete(_legacyVaultKey);
  }

  String _hashPin(String pin) =>
      pin.codeUnits.fold<int>(0, (a, b) => a + b * 31).toString();
}
