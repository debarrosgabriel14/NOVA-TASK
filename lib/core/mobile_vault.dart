import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'local_repository.dart';

Future<List<int>> _derive(Map<String, Object> input) async {
  final key =
      await Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: 600000,
        bits: 256,
      ).deriveKeyFromPassword(
        password: input['password'] as String,
        nonce: input['salt'] as List<int>,
      );
  return key.extractBytes();
}

/// Usernames are metadata; workspace contents are authenticated ciphertext.
class MobileVault implements LocalRepository {
  MobileVault._(this.username, this._preferences, this._salt, this._key);
  final String username;
  final SharedPreferencesAsync _preferences;
  final List<int> _salt;
  final SecretKey _key;
  static const prefix = 'nova_task.mobile.v1.';
  static const accountsKey = 'nova_task.mobile.accounts';
  static final _cipher = AesGcm.with256bits();

  // The key is stored only in the OS secure storage, never SharedPreferences.
  Future<String> rememberedKey() async =>
      base64Encode(await _key.extractBytes());

  static Future<MobileVault> resume(
    String username,
    String savedKey, {
    SharedPreferencesAsync? preferences,
  }) async {
    final prefs = preferences ?? SharedPreferencesAsync();
    final raw = await prefs.getString('$prefix$username');
    if (raw == null) {
      throw const FormatException(
        'Cópia local não encontrada. Entre novamente.',
      );
    }
    final bytes = base64Decode(savedKey);
    if (bytes.length != 32) {
      throw const FormatException('Chave local inválida.');
    }
    final salt = base64Decode((jsonDecode(raw) as Map)['salt'] as String);
    final vault = MobileVault._(username, prefs, salt, SecretKey(bytes));
    try {
      await vault.read();
    } catch (_) {
      vault.lock();
      rethrow;
    }
    return vault;
  }

  static Future<List<String>> accounts({
    SharedPreferencesAsync? preferences,
  }) async {
    final raw = await (preferences ?? SharedPreferencesAsync()).getString(
      accountsKey,
    );
    return raw == null ? [] : (jsonDecode(raw) as List).cast<String>();
  }

  static Future<MobileVault> unlock(
    String username,
    String password, {
    bool create = false,
    String? initialDocument,
    SharedPreferencesAsync? preferences,
  }) async {
    if (!RegExp(r'^[a-z0-9_.-]{3,32}$').hasMatch(username)) {
      throw const FormatException(
        'Use 3 a 32 letras minúsculas, números, ponto, hífen ou sublinhado.',
      );
    }
    if (password.length < 8 || password.length > 128) {
      throw const FormatException('A senha deve ter de 8 a 128 caracteres.');
    }
    final prefs = preferences ?? SharedPreferencesAsync();
    final raw = await prefs.getString('$prefix$username');
    if (create && raw != null) {
      throw const FormatException(
        'Esse usuário já existe neste aparelho. Use Entrar.',
      );
    }
    if (!create && raw == null) {
      throw const FormatException('Usuário não encontrado neste aparelho.');
    }
    final salt = raw == null
        ? List<int>.generate(16, (_) => Random.secure().nextInt(256))
        : base64Decode((jsonDecode(raw) as Map)['salt'] as String);
    final bytes = await compute(_derive, {'password': password, 'salt': salt});
    final vault = MobileVault._(username, prefs, salt, SecretKey(bytes));
    if (create) {
      final document =
          initialDocument ??
          jsonEncode({
            'schemaVersion': 1,
            'tasks': [],
            'notes': [],
            'events': [],
            'files': [],
            'focus': {
              'durationMinutes': 25,
              'remainingSeconds': 1500,
              'isRunning': false,
              'completedSessions': 0,
            },
          });
      await vault.write(document);
      final names = await accounts(preferences: prefs);
      await prefs.setString(
        accountsKey,
        jsonEncode({...names, username}.toList()),
      );
    } else {
      try {
        await vault.read();
      } catch (_) {
        throw const FormatException(
          'Senha incorreta ou dados locais danificados. Nada foi apagado.',
        );
      }
    }
    return vault;
  }

  @override
  Future<String?> read() async {
    final raw = await _preferences.getString('$prefix$username');
    if (raw == null) throw const FormatException('Cofre local não encontrado.');
    final data = jsonDecode(raw) as Map;
    final box = SecretBox.fromConcatenation(
      base64Decode(data['box'] as String),
      nonceLength: 12,
      macLength: 16,
    );
    return utf8.decode(
      await _cipher.decrypt(box, secretKey: _key, aad: utf8.encode(username)),
    );
  }

  @override
  Future<void> write(String document) async {
    final box = await _cipher.encrypt(
      utf8.encode(document),
      secretKey: _key,
      aad: utf8.encode(username),
    );
    await _preferences.setString(
      '$prefix$username',
      jsonEncode({
        'version': 1,
        'salt': base64Encode(_salt),
        'box': base64Encode(box.concatenation()),
      }),
    );
  }

  void lock() => _key.destroy();
}
