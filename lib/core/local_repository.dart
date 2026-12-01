import 'package:shared_preferences/shared_preferences.dart';

/// A small storage boundary: a database implementation can replace this MVP
/// adapter without changing tools or assistant commands.
abstract interface class LocalRepository {
  Future<String?> read();
  Future<void> write(String document);
}

class PreferencesRepository implements LocalRepository {
  PreferencesRepository({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();
  static const storageKey = 'nova_task.workspace.v1';
  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> read() => _preferences.getString(storageKey);

  @override
  Future<void> write(String document) =>
      _preferences.setString(storageKey, document);
}

class MemoryRepository implements LocalRepository {
  MemoryRepository([this.document]);
  String? document;
  @override
  Future<String?> read() async => document;
  @override
  Future<void> write(String document) async => this.document = document;
}
