import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/vault_entry.dart';


class VaultStorage {
  static const _fileName = "vault.json";

  static Future<File> _getFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File("${dir.path}/$_fileName");
  }

  static Future<List<VaultEntry>> load() async {
    final file = await _getFile();
    if (!await file.exists()) return [];

    final content = await file.readAsString();
    final List data = jsonDecode(content);
    return data.map((e) => VaultEntry.fromJson(e)).toList();
  }

  static Future<void> save(List<VaultEntry> entries) async {
    final file = await _getFile();
    final data = entries.map((e) => e.toJson()).toList();
    await file.writeAsString(jsonEncode(data));
  }
}
