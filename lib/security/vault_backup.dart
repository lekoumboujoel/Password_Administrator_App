import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../models/vault_entry.dart';
import 'encryption_service.dart';
import 'session_key.dart';

class VaultBackup {
  /// EXPORT -> Écrit le coffre chiffré dans un fichier
  static Future<void> exportVault(String path, List<VaultEntry> entries) async {
    if (SessionKey.key == null) {
      throw Exception("Coffre verrouillé");
    }

    final keyBytes = await SessionKey.key!.extractBytes();

    // 1️⃣ Convertir en JSON
    final jsonData = jsonEncode(entries.map((e) => e.toJson()).toList());

    // 2️⃣ String → bytes
    final dataBytes = Uint8List.fromList(utf8.encode(jsonData));

    // 3️⃣ Chiffrement bytes → bytes
    final encrypted = await EncryptionService.encrypt(dataBytes, keyBytes);

    // 4️⃣ Écriture dans le fichier
    final file = File(path);
    await file.writeAsBytes(encrypted);
  }

  /// IMPORT -> Lit un fichier chiffré et retourne la liste VaultEntry
  static Future<List<VaultEntry>> importVault(String path) async {
    if (SessionKey.key == null) {
      throw Exception("Coffre verrouillé");
    }

    final keyBytes = await SessionKey.key!.extractBytes();
    final file = File(path);

    if (!await file.exists()) {
      throw Exception("Fichier introuvable");
    }

    // 1️⃣ Lecture du fichier
    final encryptedBytes = await file.readAsBytes();

    // 2️⃣ Déchiffrement bytes → bytes
    final decryptedBytes = await EncryptionService.decrypt(Uint8List.fromList(encryptedBytes), keyBytes);

    // 3️⃣ Bytes → String
    final jsonStr = utf8.decode(decryptedBytes);

    // 4️⃣ JSON → Liste d'objets VaultEntry
    final List<dynamic> jsonList = jsonDecode(jsonStr);
    return jsonList.map((e) => VaultEntry.fromJson(e)).toList();
  }
}
