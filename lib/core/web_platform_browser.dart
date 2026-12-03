import 'dart:js_interop';

import 'local_repository.dart';

@JS('novaRead')
external JSPromise<JSString> _read();
@JS('novaWrite')
external JSPromise<JSAny?> _write(JSString value);
@JS('novaFlush')
external set _onLock(JSFunction value);
@JS('novaUsername')
external JSString? get _username;
String webUsername() => _username?.toDart ?? '';

class VaultRepository implements LocalRepository {
  @override
  Future<String?> read() async {
    final value = (await _read().toDart).toDart;
    return value.isEmpty ? null : value;
  }

  @override
  Future<void> write(String document) async =>
      await _write(document.toJS).toDart;
}

LocalRepository platformRepository() => VaultRepository();
void onWebLock(Future<void> Function() flush) {
  _onLock = (() => flush().toJS).toJS;
}
