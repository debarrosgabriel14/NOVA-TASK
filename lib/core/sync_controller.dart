import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'ai_client.dart';
import 'nova_store.dart';

Object? _canonical(Object? value) {
  if (value is Map) {
    final keys = value.keys.cast<String>().toList()..sort();
    return {for (final key in keys) key: _canonical(value[key])};
  }
  if (value is List) {
    final items = value.map(_canonical).toList();
    // UI ordering is local; identical entries must not cause upload ping-pong.
    if (items.every((item) => item is Map && item['id'] is String)) {
      items.sort(
        (a, b) =>
            ((a as Map)['id'] as String).compareTo((b as Map)['id'] as String),
      );
    }
    return items;
  }
  return value;
}

bool sameDocument(Object? a, Object? b) =>
    jsonEncode(_canonical(a)) == jsonEncode(_canonical(b));

/// Three-way merge: unchanged entries accept edits/deletions from the other
/// device; simultaneous edits retain both versions instead of discarding one.
Map<String, dynamic> mergeDocuments(
  Map<String, dynamic>? base,
  Map<String, dynamic> local,
  Map<String, dynamic> remote,
) {
  final merged = <String, dynamic>{'schemaVersion': 1};
  for (final key in ['tasks', 'notes', 'events', 'files']) {
    Map<String, dynamic> entries(Map<String, dynamic>? doc) => {
      for (final item in (doc?[key] as List? ?? []))
        (item as Map)['id'] as String: item,
    };
    final b = entries(base), l = entries(local), r = entries(remote);
    final output = <Map<String, dynamic>>[];
    for (final id in {...l.keys, ...r.keys, ...b.keys}) {
      final before = b[id], here = l[id], there = r[id];
      dynamic chosen;
      if (sameDocument(here, there)) {
        chosen = here;
      } else if (sameDocument(here, before)) {
        chosen = there;
      } else if (sameDocument(there, before)) {
        chosen = here;
      } else if (here == null || there == null) {
        // An edit concurrent with deletion survives.
        chosen = here ?? there;
      } else {
        chosen = here;
        final copy = Map<String, dynamic>.from(there as Map);
        copy['id'] =
            'conflict-${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 30)}';
        final titleKey = key == 'files' ? 'name' : 'title';
        final title = (copy[titleKey] as String?) ?? '';
        copy[titleKey] =
            '${title.substring(0, min(title.length, 210))} (outra versão)';
        output.add(copy);
      }
      if (chosen != null) output.add(Map<String, dynamic>.from(chosen as Map));
    }
    merged[key] = output;
  }
  return merged;
}

class SyncController extends ChangeNotifier {
  SyncController(this.store);
  final NovaStore store;
  AiClient? _client;
  Timer? _poll;
  bool _disposed = false, busy = false;
  int _generation = 0;
  String? username, serverId;
  String message = 'Conecte a conta do servidor para sincronizar.';
  bool get connected => _client != null;
  bool paused = false;

  void reportStatus(String value) {
    if (_disposed) return;
    message = value;
    notifyListeners();
  }

  Future<void> connectWeb(String name) async {
    if (_disposed) return;
    final generation = _generation + 1;
    try {
      await connect(AiClient(), expectedUsername: name);
    } catch (e) {
      if (_disposed || generation != _generation) return;
      message = e is FormatException
          ? e.message.toString()
          : 'Modo local. Tentando reconectar ao PC em 15 segundos.';
      notifyListeners();
      _poll = Timer(
        const Duration(seconds: 15),
        () => unawaited(connectWeb(name)),
      );
    }
  }

  Future<void> connect(
    AiClient client, {
    required String expectedUsername,
  }) async {
    paused = false;
    if (_disposed) {
      client.close();
      return;
    }
    final generation = ++_generation;
    _poll?.cancel();
    _client?.close();
    _client = null;
    try {
      final account = await client.account();
      if (_disposed || generation != _generation) {
        client.close();
        return;
      }
      final name = account['username'], id = account['serverId'];
      if (name != expectedUsername || id is! String || id.isEmpty) {
        throw const FormatException(
          'Conta diferente ou servidor antigo. Atualize o servidor do PC.',
        );
      }
      final identity = '$id/$name';
      final checkpoint = store.syncCheckpoint;
      if (checkpoint != null && checkpoint['identity'] != identity) {
        throw const FormatException(
          'Este espaço já está ligado a outra conta ou servidor. Abra um perfil local separado para conectar outra conta.',
        );
      }
      if (checkpoint == null) {
        // Pin the identity before any upload, including when the network fails.
        await store.applySynced(store.sharedDocument(), {'identity': identity});
        if (store.storageError != null) {
          throw FormatException(store.storageError!);
        }
      }
      if (_disposed || generation != _generation) {
        client.close();
        return;
      }
      username = name as String;
      serverId = id;
      _client = client;
      _poll = Timer.periodic(
        const Duration(seconds: 15),
        (_) => unawaited(synchronize()),
      );
      await synchronize();
    } catch (_) {
      client.close();
      rethrow;
    }
  }

  Future<void> synchronize() async {
    if (busy || _disposed || _client == null) return;
    final client = _client!, generation = _generation;
    bool active() => !_disposed && generation == _generation;
    busy = true;
    message = 'Sincronizando com o PC…';
    notifyListeners();
    try {
      if (store.storageError != null) {
        throw FormatException(store.storageError!);
      }
      for (var attempt = 0; attempt < 3; attempt++) {
        final response = await client.workspace();
        if (!active()) return;
        if (response['username'] != username ||
            response['serverId'] != serverId) {
          throw const FormatException(
            'A conta conectada mudou. Reconecte o NOVA Connect.',
          );
        }
        final revision = response['revision'];
        if (revision is! int || revision < 0) {
          throw const FormatException('Revisão inválida do servidor.');
        }
        final snapshot = store.sharedDocument();
        final remote = response['document'] as Map<String, dynamic>?;
        if (remote != null) NovaStore.validateShared(remote);
        final base = store.syncCheckpoint?['base'] as Map<String, dynamic>?;
        if (base != null) NovaStore.validateShared(base);
        final merged = remote == null
            ? snapshot
            : mergeDocuments(base, snapshot, remote);
        NovaStore.validateShared(merged);
        if (!sameDocument(merged, remote)) {
          try {
            await client.workspace({
              'username': username,
              'serverId': serverId,
              'revision': revision,
              'document': merged,
            });
          } on ServerException catch (e) {
            if (e.status == 409 && attempt < 2) continue;
            rethrow;
          }
        }
        if (!active()) return;
        // Include edits made while the upload was in flight. They are uploaded
        // on the next pass; the checkpoint is only the acknowledged server copy.
        final current = store.sharedDocument();
        final applied = sameDocument(snapshot, current)
            ? merged
            : mergeDocuments(snapshot, current, merged);
        await store.applySynced(applied, {
          'identity': '$serverId/$username',
          'base': merged,
        });
        if (!active()) return;
        if (store.storageError != null) {
          throw FormatException(store.storageError!);
        }
        message = sameDocument(applied, merged)
            ? 'Sincronizado com $username. Atualização automática a cada 15 segundos.'
            : 'Cópia recebida. Novas alterações locais serão enviadas na próxima atualização.';
        break;
      }
    } on ServerException catch (e) {
      if (active()) {
        message = e.status == 401
            ? 'Sessão expirada. Reconecte sua conta; os dados locais foram mantidos.'
            : e.status == 404
            ? 'Atualize o servidor do PC para habilitar a sincronização.'
            : e.message.toString();
        if (e.status == 401) {
          _poll?.cancel();
          _client?.close();
          _client = null;
        }
      }
    } on FormatException catch (e) {
      if (active()) message = e.message.toString();
    } catch (_) {
      if (active()) message = 'PC indisponível. Dados salvos neste dispositivo; nova tentativa em 15 segundos enquanto o app estiver aberto.';
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  void disconnect() {
    paused = true;
    _generation++;
    _poll?.cancel();
    _client?.close();
    _client = null;
    message = 'Sincronização pausada. Seus dados continuam neste dispositivo.';
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    disconnect();
    super.dispose();
  }
}
