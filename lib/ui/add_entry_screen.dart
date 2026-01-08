import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/vault_entry.dart';
import '../security/encryption_service.dart';
import '../security/session_key.dart';
import 'dart:typed_data';


class AddEntryScreen extends StatefulWidget {
  @override
  State<AddEntryScreen> createState() => _AddEntryScreenState();
}

class _AddEntryScreenState extends State<AddEntryScreen> {
  final siteCtrl = TextEditingController();
  final loginCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  final noteCtrl = TextEditingController();

  Future<void> _save() async {
    if (siteCtrl.text.isEmpty || passCtrl.text.isEmpty) return;
    if (SessionKey.key == null) return;

    final keyBytes = await SessionKey.key!.extractBytes();

    final passwordBytes = utf8.encode(passCtrl.text); // String → bytes
    final encrypted = await EncryptionService.encrypt(Uint8List.fromList(passwordBytes), keyBytes);

    final entry = VaultEntry(
      id: const Uuid().v4(),
      site: siteCtrl.text,
      login: loginCtrl.text,
      password: encrypted, // ✅ Uint8List
      note: noteCtrl.text,
    );


    Navigator.pop(context, entry);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Ajouter un compte")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: siteCtrl,
              decoration: const InputDecoration(labelText: "Site"),
            ),
            TextField(
              controller: loginCtrl,
              decoration: const InputDecoration(labelText: "Identifiant"),
            ),
            TextField(
              controller: passCtrl,
              decoration: const InputDecoration(labelText: "Mot de passe"),
              obscureText: true, // 🔐 IMPORTANT
            ),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: "Note"),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _save,
              child: const Text("Enregistrer"),
            ),
          ],
        ),
      ),
    );
  }
}
