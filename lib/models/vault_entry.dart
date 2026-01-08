import 'dart:typed_data';

class VaultEntry {
  final String id;
  final String site;
  final String login;
  final Uint8List password; // ✅ bytes chiffrés
  final String note;

  VaultEntry({
    required this.id,
    required this.site,
    required this.login,
    required this.password,
    required this.note,
  });

  factory VaultEntry.fromJson(Map<String, dynamic> json) {
    return VaultEntry(
      id: json['id'],
      site: json['site'],
      login: json['login'],
      password: Uint8List.fromList(List<int>.from(json['password'])),
      note: json['note'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'site': site,
      'login': login,
      'password': password.toList(), // ✅ Uint8List → List<int>
      'note': note,
    };
  }
}
