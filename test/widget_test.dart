import 'package:flutter_test/flutter_test.dart';
import 'package:moovmoney_refonte/models/credential.dart';
import 'package:moovmoney_refonte/services/crypto_service.dart';

void main() {
  test('Credential encode/decode roundtrip', () {
    final now = DateTime(2026, 5, 24);
    final original = Credential(
      id: 'abc',
      projectName: 'MoovMoney',
      email: 'test@example.com',
      password: 'secret',
      platform: PlatformType.web,
      storageFolder: '/drive/projets',
      createdAt: now,
      updatedAt: now,
    );

    final decoded = Credential.decodeList(Credential.encodeList([original])).first;

    expect(decoded.id, original.id);
    expect(decoded.projectName, original.projectName);
    expect(decoded.email, original.email);
    expect(decoded.storageFolder, original.storageFolder);
  });

  test('Crypto wrap/unwrap et chiffrement vault', () {
    final masterKey = CryptoService.generateMasterKey();
    final salt = CryptoService.generateSalt();
    const pin = '123456';

    final wrapped = CryptoService.wrapSecret(masterKey, pin, salt);
    final unwrapped = CryptoService.unwrapSecret(wrapped, pin, salt);
    expect(unwrapped, masterKey);

    const payload = '{"items":[]}';
    final encrypted = CryptoService.encryptData(payload, masterKey);
    final decrypted = CryptoService.decryptData(encrypted, masterKey);
    expect(decrypted, payload);
  });
}
