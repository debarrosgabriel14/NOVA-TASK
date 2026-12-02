import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nova_task/core/assistant_engine.dart';
import 'package:nova_task/core/calculator_engine.dart';
import 'package:nova_task/core/focus_controller.dart';
import 'package:nova_task/core/local_repository.dart';
import 'package:nova_task/core/models.dart';
import 'package:nova_task/core/nova_store.dart';
import 'package:nova_task/core/tool_id.dart';

void main() {
  group('Arithmetic parser', () {
    final calculator = CalculatorEngine();
    test('respects precedence, parentheses, unary signs and powers', () {
      expect(calculator.evaluate('2 + 3 × (4 - 1)'), 11);
      expect(calculator.evaluate('-2^2'), -4);
      expect(calculator.evaluate('2^3^2'), 512);
      expect(calculator.evaluate('2^-2'), 0.25);
      expect(calculator.evaluate('12,5 + 50%'), 13);
    });
    test('rejects division by zero, non-finite and malformed input', () {
      for (final expression in [
        '1/0',
        '2+(',
        '1.2.3',
        'NaN',
        '2x4',
        '10^999',
        'unknown(4)',
        '2 3',
      ]) {
        expect(
          () => calculator.evaluate(expression),
          throwsFormatException,
          reason: expression,
        );
      }
    });
    test('formatted scientific results retain exponent and can be reused', () {
      final large = calculator.evaluate('10^30');
      expect(calculator.evaluate(formatCalculatorResult(large)), large);
      final small = formatCalculatorResult(calculator.evaluate('1/10000000'));
      expect(calculator.evaluate('$small + 1'), closeTo(1.0000001, 1e-12));
      expect(calculator.evaluate('1e-3 + 2E+2'), 200.001);
    });
  });

  group('Workspace storage', () {
    test(
      'persists tasks, notes, calendar and focus through a new instance',
      () async {
        final repository = MemoryRepository();
        final first = NovaStore(repository: repository);
        await first.initialize();
        final task = first.addTask(
          'Revisar matemática',
          priority: TaskPriority.high,
        );
        first.toggleTask(task);
        final note = first.addNote(
          title: 'Ideias',
          body: 'Primeira linha\nSegunda linha',
        );
        first.updateNote(note, body: 'Versão final');
        first.addEvent('Estudo', DateTime(2026, 12, 1), time: '14:30');
        first.setFocusState(
          const FocusState(
            durationMinutes: 10,
            remainingSeconds: 321,
            completedSessions: 2,
          ),
        );
        await first.flush();
        final second = NovaStore(repository: repository);
        await second.initialize();
        expect(second.tasks.single.done, isTrue);
        expect(second.tasks.single.priority, TaskPriority.high);
        expect(second.notes.single.body, 'Versão final');
        expect(second.events.single.time, '14:30');
        expect(second.focusState.remainingSeconds, 321);
        expect(second.focusState.completedSessions, 2);
        expect(second.storageError, isNull);
        first.dispose();
        second.dispose();
      },
    );

    test('invalid imports never replace current data', () async {
      final store = NovaStore(repository: MemoryRepository());
      await store.initialize();
      store.addTask('Preservar');
      final valid = store.exportBackup();
      final invalid = jsonDecode(valid) as Map<String, dynamic>;
      invalid['notes'] = [
        {'id': 'bad'},
      ];
      await expectLater(
        store.importBackup(jsonEncode(invalid)),
        throwsFormatException,
      );
      expect(store.tasks.single.title, 'Preservar');
      invalid['schemaVersion'] = 999;
      await expectLater(
        store.importBackup(jsonEncode(invalid)),
        throwsFormatException,
      );
      expect(store.tasks.single.title, 'Preservar');
      await store.flush();
      store.dispose();
    });

    test(
      'duplicate identifiers and invalid dates/times are rejected',
      () async {
        final store = NovaStore(repository: MemoryRepository());
        await store.initialize();
        store.addTask('Uma');
        final invalid =
            jsonDecode(store.exportBackup()) as Map<String, dynamic>;
        (invalid['tasks'] as List).add((invalid['tasks'] as List).first);
        await expectLater(
          store.importBackup(jsonEncode(invalid)),
          throwsFormatException,
        );
        expect(
          () => store.addEvent('X', DateTime(2026, 12), time: '25:99'),
          throwsFormatException,
        );
        expect(
          () => readDate({'date': '2026-02-31T10:00:00.000'}, 'date'),
          throwsFormatException,
        );
        await store.flush();
        store.dispose();
      },
    );

    test(
      'read corruption is preserved until an explicit valid import',
      () async {
        final repository = MemoryRepository('{corrupted');
        final store = NovaStore(repository: repository);
        await store.initialize();
        expect(store.storageError, isNotNull);
        expect(store.unreadableBackup, '{corrupted');
        store.addTask('Temporária');
        await store.flush();
        expect(repository.document, '{corrupted');
        await store.importBackup(store.exportBackup());
        expect(store.storageError, isNull);
        expect(jsonDecode(repository.document!)['schemaVersion'], 1);
        store.dispose();
      },
    );

    test('writes execute in order and recover after a failure', () async {
      final repository = _ControlledRepository();
      final store = NovaStore(repository: repository);
      await store.initialize();
      store.addTask('Primeira');
      final firstWrite = store.flush();
      await Future<void>.delayed(Duration.zero);
      store.addTask('Segunda');
      final secondWrite = store.flush();
      expect(repository.writes.length, 1);
      repository.writes.first.completeError(StateError('disk unavailable'));
      await firstWrite;
      expect(store.storageError, isNotNull);
      expect(store.isSaving, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(repository.writes.length, 2);
      repository.writes[1].complete();
      await secondWrite;
      expect(store.storageError, isNull);
      expect(store.isSaving, isFalse);
      expect((jsonDecode(repository.document!)['tasks'] as List).length, 2);
      store.dispose();
    });

    test('blank note title remains editable and has a safe fallback', () async {
      final store = NovaStore(repository: MemoryRepository());
      await store.initialize();
      final id = store.addNote();
      store.updateNote(id, title: '  ');
      expect(store.notes.single.title, 'Sem título');
      await store.flush();
      store.dispose();
    });
  });

  group('Focus deadline', () {
    test(
      'survives a restart, counts elapsed closed time, completes only once',
      () async {
        var clock = DateTime(2026, 11, 30, 10);
        final repository = MemoryRepository();
        final store = NovaStore(repository: repository, now: () => clock);
        await store.initialize();
        final focus = FocusController(store, now: () => clock);
        focus.start(minutes: 2);
        clock = clock.add(const Duration(seconds: 30));
        expect(focus.remainingSeconds, 90);
        await store.flush();
        focus.dispose();
        store.dispose();
        clock = clock.add(const Duration(minutes: 3));
        final reopened = NovaStore(repository: repository, now: () => clock);
        await reopened.initialize();
        final resumed = FocusController(reopened, now: () => clock);
        expect(resumed.isRunning, isFalse);
        expect(resumed.remainingSeconds, 0);
        expect(resumed.completedSessions, 1);
        resumed.refresh();
        expect(resumed.completedSessions, 1);
        resumed.dispose();
        await reopened.flush();
        reopened.dispose();
      },
    );

    test(
      'pause preserves remaining duration and resume uses a new deadline',
      () async {
        var clock = DateTime(2026, 11, 30, 10);
        final store = NovaStore(repository: MemoryRepository());
        await store.initialize();
        final focus = FocusController(store, now: () => clock);
        focus.start(minutes: 1);
        clock = clock.add(const Duration(seconds: 20));
        focus.pause();
        clock = clock.add(const Duration(minutes: 5));
        expect(focus.remainingSeconds, 40);
        focus.resume();
        clock = clock.add(const Duration(seconds: 10));
        expect(focus.remainingSeconds, 30);
        focus.reset();
        expect(focus.remainingSeconds, 60);
        expect(focus.isRunning, isFalse);
        focus.dispose();
        await store.flush();
        store.dispose();
      },
    );
  });

  group('Local assistant', () {
    test(
      'known commands affect only internal tools and unknown input is honest',
      () async {
        final store = NovaStore(repository: MemoryRepository());
        await store.initialize();
        final focus = FocusController(store);
        final assistant = AssistantEngine();
        expect(assistant.execute('abrir calendário', store, focus).openTools, [
          ToolId.calendar,
        ]);
        final split = assistant.execute(
          'dividir notas e calculadora',
          store,
          focus,
        );
        expect(split.split, isTrue);
        expect(split.openTools, [ToolId.notes, ToolId.calculator]);
        assistant.execute('tarefa Estudar matemática', store, focus);
        assistant.execute('nota Ideias de um projeto', store, focus);
        expect(store.tasks.single.title, 'Estudar matemática');
        expect(store.notes.single.body, 'Ideias de um projeto');
        assistant.execute('foco 5', store, focus);
        expect(focus.isRunning, isTrue);
        expect(focus.durationMinutes, 5);
        expect(
          assistant.execute('calcular 10^20', store, focus).message,
          contains('100000000000000000000'),
        );
        expect(
          assistant.execute('apague tudo', store, focus).message,
          contains('não interpreta'),
        );
        expect(store.tasks.length, 1);
        expect(
          assistant.execute('ajuda', store, focus).message,
          contains('comandos locais, mesmo offline'),
        );
        focus.dispose();
        await store.flush();
        store.dispose();
      },
    );
  });
}

class _ControlledRepository implements LocalRepository {
  final writes = <Completer<void>>[];
  String? document;
  @override
  Future<String?> read() async => document;
  @override
  Future<void> write(String value) async {
    final completer = Completer<void>();
    writes.add(completer);
    await completer.future;
    document = value;
  }
}
