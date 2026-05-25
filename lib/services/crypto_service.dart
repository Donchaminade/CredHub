import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart';

class CryptoService {
  static const _iterations = 12000;

  static Uint8List generateSalt([int length = 16]) {
    final random = Random.secure();
    return Uint8List.fromList(List.generate(length, (_) => random.nextInt(256)));
  }

  static Uint8List generateMasterKey() {
    final random = Random.secure();
    return Uint8List.fromList(List.generate(32, (_) => random.nextInt(256)));
  }

  static Uint8List deriveKey(String secret, Uint8List salt) {
    var block = Uint8List.fromList(utf8.encode(secret));
    for (var i = 0; i < _iterations; i++) {
      block = Uint8List.fromList(sha256.convert([...block, ...salt, i]).bytes);
    }
    return Uint8List.fromList(block);
  }

  static String wrapSecret(Uint8List payload, String secret, Uint8List salt) {
    final key = Key(deriveKey(secret, salt));
    final iv = IV.fromSecureRandom(16);
    final encrypter = Encrypter(AES(key));
    final encrypted = encrypter.encrypt(base64Encode(payload), iv: iv);
    return '${iv.base64}:${encrypted.base64}';
  }

  static Uint8List? unwrapSecret(String wrapped, String secret, Uint8List salt) {
    try {
      final parts = wrapped.split(':');
      if (parts.length != 2) return null;
      final iv = IV.fromBase64(parts[0]);
      final key = Key(deriveKey(secret, salt));
      final encrypter = Encrypter(AES(key));
      final decrypted = encrypter.decrypt64(parts[1], iv: iv);
      return base64Decode(decrypted);
    } catch (_) {
      return null;
    }
  }

  static String encryptData(String plaintext, Uint8List masterKey) {
    final key = Key(masterKey);
    final iv = IV.fromSecureRandom(16);
    final encrypter = Encrypter(AES(key));
    final encrypted = encrypter.encrypt(plaintext, iv: iv);
    return '${iv.base64}:${encrypted.base64}';
  }

  static String? decryptData(String wrapped, Uint8List masterKey) {
    try {
      final parts = wrapped.split(':');
      if (parts.length != 2) return null;
      final iv = IV.fromBase64(parts[0]);
      final key = Key(masterKey);
      final encrypter = Encrypter(AES(key));
      return encrypter.decrypt64(parts[1], iv: iv);
    } catch (_) {
      return null;
    }
  }

  static String encodeSalt(Uint8List salt) => base64Encode(salt);

  static Uint8List decodeSalt(String encoded) => base64Decode(encoded);
}
