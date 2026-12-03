import 'local_repository.dart';

LocalRepository platformRepository() => PreferencesRepository();
void onWebLock(Future<void> Function() flush) {}
String webUsername() => '';
