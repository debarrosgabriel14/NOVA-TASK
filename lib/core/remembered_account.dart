import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// One active device session. No account password is retained.
class RememberedAccount {
  const RememberedAccount();
  static const storageKey = 'nova.remembered.account.v1';
  static const storage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );

  Future<Map<String, dynamic>?> read() async {
    final raw = await storage.read(key: storageKey);
    if (raw == null) return null;
    final data = jsonDecode(raw);
    if (data is! Map<String, dynamic> ||
        data['localUsername'] is! String ||
        data['key'] is! String) {
      throw const FormatException('Sessão local inválida. Entre novamente.');
    }
    return data;
  }

  Future<void> save(Map<String, dynamic> data) async {
    final value = jsonEncode(data);
    await storage.write(key: storageKey, value: value);
    if (await storage.read(key: storageKey) != value) {
      throw StateError('O aparelho não conseguiu guardar a sessão protegida.');
    }
  }

  Future<void> clear() async {
    await storage.delete(key: storageKey);
    if (await storage.read(key: storageKey) != null) {
      throw StateError('O aparelho não conseguiu remover a sessão protegida.');
    }
  }
}
