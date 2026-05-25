import 'package:moovmoney_refonte/services/local_storage_service.dart';

class PreferencesService {
  PreferencesService({LocalStorageService? storage})
      : _storage = storage ?? LocalStorageService();

  static const _exportThresholdKey = 'export_reminder_threshold';
  static const _exportSnoozedCountKey = 'export_reminder_snoozed_count';
  static const _exportDisabledKey = 'export_reminder_disabled';
  static const _emergencyHintKey = 'emergency_hint';

  static const int defaultExportThreshold = 10;
  static const List<int> thresholdPresets = [10, 20, 30, 40, 50];

  final LocalStorageService _storage;

  int getExportReminderThreshold() =>
      _storage.readInt(_exportThresholdKey) ?? defaultExportThreshold;

  Future<void> setExportReminderThreshold(int value) async {
    await _storage.writeInt(_exportThresholdKey, value.clamp(5, 200));
  }

  int getExportSnoozedCount() => _storage.readInt(_exportSnoozedCountKey) ?? 0;

  Future<void> snoozeExportReminder(int currentCount) async {
    await _storage.writeInt(_exportSnoozedCountKey, currentCount);
  }

  bool isExportReminderDisabled() => _storage.readBool(_exportDisabledKey) ?? false;

  Future<void> setExportReminderDisabled(bool disabled) async {
    await _storage.writeBool(_exportDisabledKey, disabled);
  }

  bool shouldShowExportReminder(int credentialCount) {
    if (isExportReminderDisabled()) return false;
    final threshold = getExportReminderThreshold();
    if (credentialCount < threshold) return false;
    if (credentialCount <= getExportSnoozedCount()) return false;
    return true;
  }

  String? getEmergencyHint() => _storage.readString(_emergencyHintKey);

  Future<void> setEmergencyHint(String? hint) async {
    if (hint == null || hint.isEmpty) {
      await _storage.delete(_emergencyHintKey);
    } else {
      await _storage.writeString(_emergencyHintKey, hint);
    }
  }
}
