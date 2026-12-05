import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'local_repository.dart';
import 'models.dart';
import 'work_file.dart';
import 'sync_controller.dart';
import 'ai_client.dart';

class NovaStore extends ChangeNotifier {
  NovaStore({LocalRepository? repository, DateTime Function()? now})
    : _repository = repository ?? PreferencesRepository(),
      _now = now ?? DateTime.now;

  final LocalRepository _repository;
  late final SyncController sync = SyncController(this);
  Map<String, dynamic>? syncCheckpoint;
  // Mobile account ownership stays with the gate; tools get independent clients.
  AiClient? Function()? mobileClientFactory;
  Future<void> Function(AiClient, String)? persistMobileAccount;
  String? mobileUsername;
  final DateTime Function() _now;
  List<TaskItem> _tasks = [];
  List<NoteItem> _notes = [];
  List<CalendarEvent> _events = [];
  FocusState _focusState = const FocusState();
  List<TaskItem> get tasks => List.unmodifiable(_tasks);
  List<NoteItem> get notes => List.unmodifiable(_notes);
  List<CalendarEvent> get events => List.unmodifiable(_events);
  FocusState get focusState => _focusState;
  bool loading = true;
  bool isSaving = false;
  String? storageError;
  String? unreadableBackup;
  bool _canWrite = true;
  bool _disposed = false;
  bool _initialized = false;
  int _serial = 0;
  final String _deviceNonce = List.generate(
    4,
    (_) => Random.secure().nextInt(1 << 30).toRadixString(36),
  ).join();
  int _revision = 0;
  int _savedRevision = 0;
  int _queuedWrites = 0;
  Timer? _debounce;
  Future<void> _pending = Future.value();

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final document = await _repository.read();
      unreadableBackup = document;
      if (document != null) {
        _apply(_decode(document));
        final metadata = (jsonDecode(document) as Map)['_sync'];
        if (metadata is Map<String, dynamic>) syncCheckpoint = metadata;
      }
      unreadableBackup = null;
    } catch (_) {
      _canWrite = false;
      storageError =
          'Não foi possível ler os dados locais. Seus dados existentes '
          'foram preservados. Importe um backup válido para recuperar.';
    }
    loading = false;
    _notify();
  }

  List<WorkFile> _files = [];
  List<WorkFile> get files => List.unmodifiable(_files);
  String createFile(String name, FileKind kind, {String? body}) {
    final f = WorkFile(
      _id(),
      _title(name),
      kind,
      body ?? (kind == FileKind.sheet ? '{}' : ''),
    );
    WorkFile.fromJson(f.toJson());
    _files.add(f);
    _changed();
    return f.id;
  }

  void editFile(String id, {String? name, String? body}) {
    final i = _files.indexWhere((v) => v.id == id);
    if (i < 0) return;
    final prev = _files[i];
    final f = WorkFile(
      id,
      name == null ? prev.name : _title(name),
      prev.kind,
      body ?? prev.body,
    );
    WorkFile.fromJson(f.toJson());
    _files[i] = f;
    _changed();
  }

  void deleteFile(String id) {
    _files.removeWhere((v) => v.id == id);
    _changed();
  }

  String _id() {
    final prefix = _now().microsecondsSinceEpoch;
    String id;
    do {
      id = '$prefix-$_deviceNonce-${_serial++}';
    } while (_tasks.any((t) => t.id == id) ||
        _notes.any((n) => n.id == id) ||
        _events.any((e) => e.id == id) ||
        _files.any((f) => f.id == id));
    return id;
  }

  String addTask(String title, {TaskPriority priority = TaskPriority.normal}) {
    final id = _id();
    _tasks.add(
      TaskItem(
        id: id,
        title: _title(title),
        createdAt: _now(),
        priority: priority,
      ),
    );
    _changed();
    return id;
  }

  void toggleTask(String id) {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index < 0) return;
    _tasks[index] = _tasks[index].copyWith(done: !_tasks[index].done);
    _changed();
  }

  void updateTaskTitle(String id, String title) {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index < 0) return;
    _tasks[index] = _tasks[index].copyWith(title: _title(title));
    _changed();
  }

  void setTaskStage(String id, {required bool done, required bool inProgress}) {
    final i = _tasks.indexWhere((t) => t.id == id);
    if (i < 0) return;
    _tasks[i] = _tasks[i].copyWith(done: done, inProgress: inProgress);
    _changed();
  }

  void changePriority(String id, TaskPriority priority) {
    final i = _tasks.indexWhere((t) => t.id == id);
    if (i < 0) return;
    _tasks[i] = _tasks[i].copyWith(priority: priority);
    _changed();
  }

  void rescheduleEvent(String id, DateTime date) {
    final i = _events.indexWhere((e) => e.id == id);
    if (i < 0) return;
    final e = _events[i];
    _events[i] = CalendarEvent(
      id: id,
      title: e.title,
      date: DateTime(date.year, date.month, date.day),
      time: e.time,
    );
    _changed();
  }

  void deleteTask(String id) {
    _tasks.removeWhere((t) => t.id == id);
    _changed();
  }

  String addNote({String title = 'Sem título', String body = ''}) {
    if (body.length > 200000) {
      throw const FormatException(
        'Nota muito longa (máximo 200 mil caracteres).',
      );
    }
    final id = _id();
    _notes.insert(
      0,
      NoteItem(id: id, title: _title(title), body: body, updatedAt: _now()),
    );
    _changed();
    return id;
  }

  void updateNote(String id, {String? title, String? body}) {
    final index = _notes.indexWhere((n) => n.id == id);
    if (index < 0) return;
    if (body != null && body.length > 200000) {
      throw const FormatException(
        'Nota muito longa (máximo 200 mil caracteres).',
      );
    }
    _notes[index] = _notes[index].copyWith(
      title: title == null
          ? null
          : _title(title.trim().isEmpty ? 'Sem título' : title),
      body: body,
      updatedAt: _now(),
    );
    _changed();
  }

  void deleteNote(String id) {
    _notes.removeWhere((n) => n.id == id);
    _changed();
  }

  String addEvent(String title, DateTime date, {String? time}) {
    if (date.year < 1900 || date.year > 9999) {
      throw const FormatException('Data fora do intervalo.');
    }
    if (time != null && !validTime(time)) {
      throw const FormatException('Use um horário no formato HH:mm.');
    }
    final id = _id();
    _events.add(
      CalendarEvent(
        id: id,
        title: _title(title),
        date: DateTime(date.year, date.month, date.day),
        time: time,
      ),
    );
    _changed();
    return id;
  }

  void deleteEvent(String id) {
    _events.removeWhere((e) => e.id == id);
    _changed();
  }

  void setFocusState(FocusState state) {
    _focusState = state;
    _changed();
  }

  static String _title(String text) {
    final title = text.trim();
    if (title.isEmpty || title.length > 240) {
      throw const FormatException('O título deve ter de 1 a 240 caracteres.');
    }
    return title;
  }

  void _changed() {
    _revision++;
    if (_canWrite) {
      isSaving = true;
      _debounce?.cancel();
      _debounce = Timer(
        const Duration(milliseconds: 250),
        () => unawaited(flush()),
      );
    }
    _notify();
  }

  /// Flushes pending edits in order. Errors stay visible on [storageError]; the
  /// in-memory workspace remains usable and can be exported for recovery.
  Future<void> flush() {
    _debounce?.cancel();
    _debounce = null;
    if (!_canWrite || _revision == _savedRevision) return _pending;
    final revision = _revision;
    final document = exportBackup(includeSync: true);
    _queuedWrites++;
    _pending = _pending.then((_) async {
      try {
        await _repository.write(document);
        _savedRevision = revision;
        storageError = null;
      } catch (_) {
        storageError =
            'Não foi possível salvar neste dispositivo. Exporte um backup '
            'antes de fechar e tente salvar novamente.';
      }
      _queuedWrites--;
      isSaving = _queuedWrites > 0 || _debounce != null;
      _notify();
    });
    return _pending;
  }

  String exportBackup({bool includeSync = false}) =>
      const JsonEncoder.withIndent('  ').convert({
        'schemaVersion': 1,
        'tasks': _tasks.map((t) => t.toJson()).toList(),
        'notes': _notes.map((n) => n.toJson()).toList(),
        'events': _events.map((e) => e.toJson()).toList(),
        'focus': _focusState.toJson(),
        'files': _files.map((v) => v.toJson()).toList(),
        if (includeSync && syncCheckpoint != null) '_sync': syncCheckpoint,
      });

  Map<String, dynamic> sharedDocument() =>
      (jsonDecode(exportBackup()) as Map<String, dynamic>)..remove('focus');

  static void validateShared(Map<String, dynamic> document) {
    _decode(jsonEncode({...document, 'focus': const FocusState().toJson()}));
  }

  Future<void> applySynced(
    Map<String, dynamic> document,
    Map<String, dynamic> checkpoint,
  ) async {
    if (sameDocument(document, sharedDocument()) &&
        sameDocument(checkpoint, syncCheckpoint)) {
      return;
    }
    _apply(_decode(jsonEncode({...document, 'focus': _focusState.toJson()})));
    syncCheckpoint = checkpoint;
    _changed();
    await flush();
  }

  /// Import is all-or-nothing: malformed or unsupported data never clears data.
  Future<void> importBackup(String document) async {
    final workspace = _decode(document);
    _apply(workspace);
    _canWrite = true;
    unreadableBackup = null;
    storageError = null;
    _changed();
    await flush();
  }

  static _Workspace _decode(String document) {
    final dynamic decoded = jsonDecode(document);
    if (decoded is! Map<String, dynamic> || decoded['schemaVersion'] != 1) {
      throw const FormatException(
        'Backup incompatível. É necessário um arquivo NOVA Task versão 1.',
      );
    }
    List<T> readList<T>(
      String key,
      T Function(Map<String, dynamic>) fromJson,
      String Function(T) id,
    ) {
      final list = decoded[key];
      if (list is! List) throw FormatException('Lista "$key" inválida.');
      final result = <T>[];
      final ids = <String>{};
      for (final item in list) {
        if (item is! Map<String, dynamic>) {
          throw FormatException('Item inválido em "$key".');
        }
        final entry = fromJson(item);
        if (!ids.add(id(entry))) {
          throw FormatException('Identificador repetido em "$key".');
        }
        result.add(entry);
      }
      return result;
    }

    final focus = decoded['focus'];
    if (focus is! Map<String, dynamic>) {
      throw const FormatException('Estado de foco ausente.');
    }
    return _Workspace(
      readList('tasks', TaskItem.fromJson, (TaskItem t) => t.id),
      readList('notes', NoteItem.fromJson, (NoteItem n) => n.id),
      readList('events', CalendarEvent.fromJson, (CalendarEvent e) => e.id),
      FocusState.fromJson(focus),
      decoded.containsKey('files')
          ? readList('files', WorkFile.fromJson, (WorkFile f) => f.id)
          : <WorkFile>[],
    );
  }

  void _apply(_Workspace value) {
    _tasks = value.tasks;
    _notes = value.notes;
    _events = value.events;
    _focusState = value.focus;
    _files = value.files;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    sync.dispose();
    _disposed = true;
    unawaited(flush());
    super.dispose();
  }
}

class _Workspace {
  const _Workspace(this.tasks, this.notes, this.events, this.focus, this.files);
  final List<WorkFile> files;
  final List<TaskItem> tasks;
  final List<NoteItem> notes;
  final List<CalendarEvent> events;
  final FocusState focus;
}
