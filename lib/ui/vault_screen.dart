import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';

import '../models/vault_entry.dart';
import '../storage/vault_storage.dart';
import '../security/encryption_service.dart';
import '../security/session_key.dart';
import '../security/auto_lock.dart';
import '../security/vault_backup.dart';
import 'add_entry_screen.dart';
import 'dart:convert';


class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key});

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  List<VaultEntry> entries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    AutoLock.start();
    _load();
  }

  @override
  void dispose() {
    AutoLock.stop();
    super.dispose();
  }

  Future<void> _load() async {
    entries = await VaultStorage.load();
    setState(() => _loading = false);
  }

  Future<void> _add() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddEntryScreen()),
    );

    if (result != null) {
      entries.add(result);
      await VaultStorage.save(entries);
      setState(() {});
    }
  }

  Future<void> _delete(VaultEntry entry) async {
    entries.removeWhere((e) => e.id == entry.id);
    await VaultStorage.save(entries);
    setState(() {});
  }

  Future<void> _copyPassword(VaultEntry entry) async {
    final clearBytes = await EncryptionService.decrypt(
      entry.password,
      await SessionKey.key!.extractBytes(),
    );

    final clearText = utf8.decode(clearBytes);

    await Clipboard.setData(ClipboardData(text: clearText));

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Mot de passe copié")),
    );
  }


  Future<void> _showPassword(VaultEntry entry) async {
    final clearBytes = await EncryptionService.decrypt(
      entry.password,
      await SessionKey.key!.extractBytes(),
    );

    final clearText = utf8.decode(clearBytes);

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text("Mot de passe"),
        content: SelectableText(clearText),
      ),
    );

    await Future.delayed(const Duration(seconds: 5));
    if (mounted && Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }


  // EXPORT VAULT CHIFFRÉ
  Future<void> _exportVault() async {
    try {
      final result = await FilePicker.platform.saveFile(
        dialogTitle: 'Sauvegarder le coffre',
        fileName: 'backup.vault',
      );
      if (result != null) {
        await VaultBackup.exportVault(result, entries);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Export terminé")),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur export : $e")),
      );
    }
  }

  // IMPORT VAULT CHIFFRÉ
  Future<void> _importVault() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['vault'],
      );
      if (result != null && result.files.single.path != null) {
        final imported = await VaultBackup.importVault(result.files.single.path!);
        entries = imported;
        await VaultStorage.save(entries);
        if (!mounted) return;
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Import terminé")),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur import : $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: AutoLock.reset,
      onPanDown: (_) => AutoLock.reset(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Coffre-fort"),
          actions: [
            IconButton(
              icon: const Icon(Icons.lock),
              tooltip: "Verrouiller",
              onPressed: () {
                SessionKey.key = null;
                Navigator.pop(context);
              },
            ),
            IconButton(
              icon: const Icon(Icons.download),
              tooltip: "Exporter",
              onPressed: _exportVault,
            ),
            IconButton(
              icon: const Icon(Icons.upload_file),
              tooltip: "Importer",
              onPressed: _importVault,
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : entries.isEmpty
                ? const Center(child: Text("Aucun compte enregistré"))
                : ListView.builder(
                    itemCount: entries.length,
                    itemBuilder: (_, i) {
                      final e = entries[i];
                      return ListTile(
                        leading: const Icon(Icons.vpn_key),
                        title: Text(e.site),
                        subtitle: Text(e.login),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.visibility),
                              tooltip: "Afficher (5s)",
                              onPressed: () => _showPassword(e),
                            ),
                            IconButton(
                              icon: const Icon(Icons.copy),
                              tooltip: "Copier",
                              onPressed: () => _copyPassword(e),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete),
                              tooltip: "Supprimer",
                              onPressed: () => _delete(e),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
        floatingActionButton: FloatingActionButton(
          onPressed: _add,
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}
