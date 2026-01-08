import 'package:flutter/material.dart';
import 'package:cryptography/cryptography.dart';
import 'package:local_auth/local_auth.dart';

import '../security/session_key.dart';
import '../security/auth_service.dart';
import 'vault_screen.dart';

class MasterPasswordScreen extends StatefulWidget {
  const MasterPasswordScreen({super.key});

  @override
  State<MasterPasswordScreen> createState() => _MasterPasswordScreenState();
}

class _MasterPasswordScreenState extends State<MasterPasswordScreen> {
  final _controller = TextEditingController();
  bool _loading = false;
  String? _error;

  final LocalAuthentication _auth = LocalAuthentication();

  Future<void> _unlock() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    bool authOk = false;

    try {
      // Vérifie si le device supporte la biométrie
      final canCheck = await _auth.canCheckBiometrics;
      final isSupported = await _auth.isDeviceSupported();

      if (canCheck && isSupported) {
        // Utilise Windows Hello / biométrie si disponible
        authOk = await AuthService.authenticate();
      } else {
        // Pas de biométrie → fallback sur mot de passe
        authOk = true;
      }
    } catch (_) {
      // En cas d'erreur, fallback sur mot de passe
      authOk = true;
    }

    if (!authOk) {
      setState(() {
        _loading = false;
        _error = "Authentification annulée";
      });
      return;
    }

    try {
      // Dérivation clé AES depuis le mot de passe maître
      final kdf = Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: 150000,
        bits: 256,
      );

      final secretKey = await kdf.deriveKey(
        secretKey: SecretKey(_controller.text.codeUnits),
        nonce: 'vault_salt'.codeUnits,
      );

      SessionKey.key = secretKey;

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const VaultScreen()),
      );
    } catch (e) {
      setState(() {
        _error = "Erreur lors du déverrouillage";
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Déverrouillage")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              "Entrez votre mot de passe maître",
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _controller,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: "Mot de passe maître",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _loading ? null : _unlock,
              child: _loading
                  ? const CircularProgressIndicator()
                  : const Text("Déverrouiller"),
            ),
          ],
        ),
      ),
    );
  }
}
