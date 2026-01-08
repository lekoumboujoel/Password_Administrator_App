import 'dart:convert';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class MasterPasswordService {
  static const _storage = FlutterSecureStorage();
  static const _hashKey = 'master_hash';
  static const _saltKey = 'master_salt';

  static final _pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 150000,
    bits: 256,
  );

  static Future<bool> isMasterPasswordSet() async {
    return await _storage.containsKey(key: _hashKey);
  }

  static Future<void> createMasterPassword(String password) async {
    final salt = _generateSalt();
    final hash = await _hashPassword(password, salt);

    await _storage.write(
        key: _saltKey, value: base64Encode(salt));
    await _storage.write(
        key: _hashKey, value: base64Encode(hash));
  }

  static Future<bool> verifyMasterPassword(String password) async {
    final saltBase64 = await _storage.read(key: _saltKey);
    final hashBase64 = await _storage.read(key: _hashKey);

    if (saltBase64 == null || hashBase64 == null) return false;

    final salt = base64Decode(saltBase64);
    final storedHash = base64Decode(hashBase64);
    final newHash = await _hashPassword(password, salt);

    return _constantTimeEquals(storedHash, newHash);
  }

  static Future<List<int>> deriveEncryptionKey(
      String password) async {
    final saltBase64 = await _storage.read(key: _saltKey);
    final salt = base64Decode(saltBase64!);

    final key = await _pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );

    return await key.extractBytes();
  }

  static List<int> _generateSalt() {
    final rand = Random.secure();
    return List<int>.generate(16, (_) => rand.nextInt(256));
  }

  static Future<List<int>> _hashPassword(
      String password, List<int> salt) async {
    final key = await _pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );
    return await key.extractBytes();
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    int result = 0;
    for (int i = 0; i < a.length; i++) {
      result |= a[i] ^ b[i];
    }
    return result == 0;
  }
}
