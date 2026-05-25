import 'package:hive_flutter/hive_flutter.dart';

class LocalStorageService {
  LocalStorageService();

  static const boxName = 'vaultkey_local';

  Box<dynamic>? _box;

  Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox(boxName);
  }

  bool contains(String key) => _box?.containsKey(key) ?? false;

  String? readString(String key) => _box?.get(key) as String?;

  bool? readBool(String key) => _box?.get(key) as bool?;

  Future<void> writeString(String key, String value) async {
    await _box?.put(key, value);
  }

  Future<void> writeBool(String key, bool value) async {
    await _box?.put(key, value);
  }

  int? readInt(String key) => _box?.get(key) as int?;

  Future<void> writeInt(String key, int value) async {
    await _box?.put(key, value);
  }

  Future<void> delete(String key) async {
    await _box?.delete(key);
  }

  Future<void> clear() async {
    await _box?.clear();
  }
}
