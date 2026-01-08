import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';

class EncryptionService {
  static final _algorithm = AesGcm.with256bits();

  // bytes → bytes
  static Future<Uint8List> encrypt(Uint8List data, List<int> keyBytes) async {
    final secretKey = SecretKey(keyBytes);
    final nonce = _algorithm.newNonce();

    final box = await _algorithm.encrypt(
      data,
      secretKey: secretKey,
      nonce: nonce,
    );

    // Retourne nonce + cipher + mac concaténés
    return Uint8List.fromList([...nonce, ...box.cipherText, ...box.mac.bytes]);
  }

  // bytes → bytes
  static Future<Uint8List> decrypt(Uint8List encryptedData, List<int> keyBytes) async {
    final secretKey = SecretKey(keyBytes);

    // AES-GCM nonce = 12 bytes, mac = 16 bytes
    final nonce = encryptedData.sublist(0, 12);
    final macBytes = encryptedData.sublist(encryptedData.length - 16);
    final cipherText = encryptedData.sublist(12, encryptedData.length - 16);

    final box = SecretBox(
      cipherText,
      nonce: nonce,
      mac: Mac(macBytes),
    );

    return Uint8List.fromList(await _algorithm.decrypt(box, secretKey: secretKey));
  }
}
