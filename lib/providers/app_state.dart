import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:moovmoney_refonte/models/credential.dart';
import 'package:moovmoney_refonte/services/auth_service.dart';
import 'package:moovmoney_refonte/services/export_service.dart';
import 'package:moovmoney_refonte/services/preferences_service.dart';
import 'package:moovmoney_refonte/services/vault_service.dart';

class AppState extends ChangeNotifier {
  AppState({
    AuthService? authService,
    VaultService? vaultService,
    ExportService? exportService,
    PreferencesService? preferences,
  })  : _vault = vaultService ?? VaultService(),
        _auth = authService ?? AuthService(),
        _export = exportService ?? ExportService(),
        _prefsOverride = preferences;

  final AuthService _auth;
  final VaultService _vault;
  late final PreferencesService _prefs;
  final PreferencesService? _prefsOverride;
  final ExportService _export;

  bool isUnlocked = false;
  bool isPinConfigured = false;
  bool needsRecoverySetup = false;
  bool deviceUnlockEnabled = false;
  bool deviceUnlockAvailable = false;
  String deviceUnlockModeLabel = 'Verrouillage du téléphone';
  int exportReminderThreshold = PreferencesService.defaultExportThreshold;
  bool exportReminderDisabled = false;
  bool exportReminderPending = false;
  bool hasEmergencyBackup = false;
  String? emergencyHint;
  List<Credential> vault = [];
  bool isLoading = true;
  String? lastUnlockedPin;

  int get total => vault.length;
  int get mobileCount => vault.where((c) => c.platform == PlatformType.mobile).length;
  int get webCount => vault.where((c) => c.platform == PlatformType.web).length;
  int get desktopCount => vault.where((c) => c.platform == PlatformType.desktop).length;

  List<Credential> get recent =>
      [...vault]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  /// Session active en mémoire (retour arrière-plan) — déverrouillage téléphone possible.
  bool get canQuickUnlockWithDevice => _vault.hasCachedMasterKey;

  Future<void> bootstrap() async {
    isLoading = true;
    notifyListeners();

    await _vault.init();
    _prefs = _prefsOverride ?? PreferencesService(storage: _vault.storage);
    isPinConfigured = _vault.isConfigured() || _vault.hasLegacyData();
    deviceUnlockEnabled = _vault.isBiometricEnabled();
    deviceUnlockAvailable = await _auth.canUseDeviceLock();
    deviceUnlockModeLabel = await _auth.deviceLockLabel();
    exportReminderThreshold = _prefs.getExportReminderThreshold();
    exportReminderDisabled = _prefs.isExportReminderDisabled();
    hasEmergencyBackup = _vault.hasEmergencyBackup();
    emergencyHint = _prefs.getEmergencyHint();

    isLoading = false;
    notifyListeners();
  }

  Future<void> loadVault() async {
    vault = await _vault.getAll();
    exportReminderPending = shouldShowExportReminder;
    notifyListeners();
  }

  void clearExportReminderPending() {
    exportReminderPending = false;
  }

  /// Valide une fois avec le verrouillage système (schéma, PIN, empreinte…).
  Future<DeviceAuthResult> validateDeviceUnlockActivation() {
    return _auth.authenticateWithDeviceLock(
      reason:
          'Autorisez CredHub à utiliser le verrouillage de votre téléphone ($deviceUnlockModeLabel)',
    );
  }

  Future<void> setupVault({
    required String pin,
    required String recoveryPhrase,
    bool enableDeviceUnlock = false,
    int? emergencySum,
    String? emergencyHint,
  }) async {
    await _vault.setupVault(
      pin: pin,
      recoveryPhrase: recoveryPhrase,
      emergencySum: emergencySum,
    );
    if (enableDeviceUnlock) {
      await _vault.setBiometricEnabled(true);
      deviceUnlockEnabled = true;
    }
    if (emergencySum != null) {
      hasEmergencyBackup = true;
      await _prefs.setEmergencyHint(emergencyHint);
      this.emergencyHint = emergencyHint;
    }
    isPinConfigured = true;
    needsRecoverySetup = false;
    lastUnlockedPin = null;
    isUnlocked = true;
    await loadVault();
    notifyListeners();
  }

  Future<bool> unlockWithPin(String pin) async {
    final ok = await _vault.unlockWithPin(pin);
    if (ok) {
      isUnlocked = true;
      needsRecoverySetup = _vault.pendingLegacyMigration;
      if (needsRecoverySetup) lastUnlockedPin = pin;
      await loadVault();
      notifyListeners();
    }
    return ok;
  }

  Future<bool> resetPinWithRecovery({
    required String recoveryPhrase,
    required String newPin,
  }) async {
    final ok = await _vault.resetPinWithRecovery(
      recoveryPhrase: recoveryPhrase,
      newPin: newPin,
    );
    if (ok) {
      isUnlocked = true;
      needsRecoverySetup = false;
      await loadVault();
      notifyListeners();
    }
    return ok;
  }

  Future<bool> changePin({
    required String currentPin,
    required String newPin,
  }) async {
    return _vault.changePin(currentPin: currentPin, newPin: newPin);
  }

  Future<bool> updateRecoveryPhrase({
    required String currentRecoveryPhrase,
    required String newRecoveryPhrase,
  }) async {
    return _vault.updateRecoveryPhrase(
      currentRecoveryPhrase: currentRecoveryPhrase,
      newRecoveryPhrase: newRecoveryPhrase,
    );
  }

  Future<bool> unlockWithDeviceLock() async {
    if (!deviceUnlockEnabled || !deviceUnlockAvailable) return false;
    if (!_vault.hasCachedMasterKey) return false;

    final result = await _auth.authenticateWithDeviceLock(
      reason: 'Déverrouillez CredHub avec $deviceUnlockModeLabel',
    );
    if (result.success) {
      isUnlocked = true;
      needsRecoverySetup = _vault.pendingLegacyMigration;
      if (vault.isEmpty) await loadVault();
      notifyListeners();
    }
    return result.success;
  }

  void softLock() {
    isUnlocked = false;
    notifyListeners();
  }

  void lock() {
    _vault.lock();
    isUnlocked = false;
    vault = [];
    notifyListeners();
  }

  /// Active ou désactive le déverrouillage téléphone. Retourne un message d'erreur si échec.
  Future<String?> setDeviceUnlockEnabled(bool value) async {
    if (value) {
      if (!deviceUnlockAvailable) {
        return 'Verrouillage du téléphone non disponible sur cet appareil.';
      }
      final result = await validateDeviceUnlockActivation();
      if (!result.success) {
        return result.message ?? 'Activation refusée.';
      }
      await _vault.setBiometricEnabled(true);
      deviceUnlockEnabled = true;
    } else {
      await _vault.setBiometricEnabled(false);
      deviceUnlockEnabled = false;
    }
    notifyListeners();
    return null;
  }

  Future<Credential> addCredential(Credential draft) async {
    final created = await _vault.add(draft);
    await loadVault();
    return created;
  }

  Future<void> updateCredential(Credential credential) async {
    await _vault.update(credential);
    await loadVault();
  }

  Future<void> deleteCredential(String id) async {
    await _vault.delete(id);
    await loadVault();
  }

  bool get shouldShowExportReminder =>
      isUnlocked && _prefs.shouldShowExportReminder(vault.length);

  Future<void> setExportReminderThreshold(int value) async {
    await _prefs.setExportReminderThreshold(value);
    exportReminderThreshold = _prefs.getExportReminderThreshold();
    notifyListeners();
  }

  Future<void> snoozeExportReminder() async {
    await _prefs.snoozeExportReminder(vault.length);
    notifyListeners();
  }

  Future<void> setExportReminderDisabled(bool disabled) async {
    await _prefs.setExportReminderDisabled(disabled);
    exportReminderDisabled = disabled;
    notifyListeners();
  }

  Future<File> exportCredentials(ExportFormat format) => _export.export(vault, format);

  Future<bool> tryEmergencyUnlock(int sum) => _vault.unlockWithEmergencySum(sum);

  Future<String?> completeEmergencyRecovery({
    required int verifiedSum,
    required String newPin,
    required String newRecoveryPhrase,
    required int secretNumberA,
    required int secretNumberB,
    String? hint,
  }) async {
    try {
      await _vault.completeEmergencyRecovery(
        verifiedSum: verifiedSum,
        newPin: newPin,
        newRecoveryPhrase: newRecoveryPhrase,
        newEmergencySum: secretNumberA + secretNumberB,
      );
      await _prefs.setEmergencyHint(hint);
      hasEmergencyBackup = true;
      emergencyHint = hint;
      isUnlocked = true;
      isPinConfigured = true;
      needsRecoverySetup = false;
      await loadVault();
      return null;
    } catch (e) {
      return 'Échec de la récupération : $e';
    }
  }

  Future<String?> updateEmergencyBackup({
    required int secretNumberA,
    required int secretNumberB,
    String? hint,
  }) async {
    if (!_vault.isUnlocked) return 'Coffre verrouillé';
    final sum = secretNumberA + secretNumberB;
    if (sum < 2 || sum > 19998) return 'Somme invalide (nombres entre 1 et 9999)';
    await _vault.setupEmergencyBackup(sum);
    await _prefs.setEmergencyHint(hint);
    hasEmergencyBackup = true;
    emergencyHint = hint;
    notifyListeners();
    return null;
  }
}
