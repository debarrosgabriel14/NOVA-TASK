import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'models.dart';
import 'nova_store.dart';

/// Uses a persisted wall-clock deadline, so suspended tabs and app restarts do
/// not turn a 25-minute session into 25 minutes of foreground screen time.
/// This MVP does not schedule OS alarms or run a background service.
class FocusController extends ChangeNotifier {
  FocusController(this.store, {DateTime Function()? now})
    : _now = now ?? DateTime.now,
      _state = store.focusState {
    store.addListener(_storeChanged);
    refresh();
    _updateTicker();
  }

  final NovaStore store;
  final DateTime Function() _now;
  FocusState _state;
  Timer? _ticker;
  bool _disposed = false;
  int get durationMinutes => _state.durationMinutes;
  bool get isRunning => _state.deadline != null;
  int get completedSessions => _state.completedSessions;
  int get remainingSeconds {
    if (_state.deadline == null) return _state.remainingSeconds;
    return math.max(
      0,
      math.min(
        durationMinutes * 60,
        (_state.deadline!.difference(_now()).inMilliseconds / 1000).ceil(),
      ),
    );
  }

  double get progress =>
      (1 - remainingSeconds / (durationMinutes * 60)).clamp(0, 1);

  void setDuration(int minutes) {
    _validate(minutes);
    _commit(
      FocusState(
        durationMinutes: minutes,
        remainingSeconds: minutes * 60,
        completedSessions: completedSessions,
      ),
    );
  }

  void start({int? minutes}) {
    final duration = minutes ?? durationMinutes;
    _validate(duration);
    _commit(
      FocusState(
        durationMinutes: duration,
        remainingSeconds: duration * 60,
        deadline: _now().toUtc().add(Duration(minutes: duration)),
        completedSessions: completedSessions,
      ),
    );
  }

  void pause() {
    if (!isRunning) return;
    refresh();
    if (!isRunning) return;
    _commit(
      FocusState(
        durationMinutes: durationMinutes,
        remainingSeconds: remainingSeconds,
        completedSessions: completedSessions,
      ),
    );
  }

  void resume() {
    if (isRunning) return;
    final seconds = remainingSeconds == 0
        ? durationMinutes * 60
        : remainingSeconds;
    _commit(
      FocusState(
        durationMinutes: durationMinutes,
        remainingSeconds: seconds,
        deadline: _now().toUtc().add(Duration(seconds: seconds)),
        completedSessions: completedSessions,
      ),
    );
  }

  void reset() => _commit(
    FocusState(
      durationMinutes: durationMinutes,
      remainingSeconds: durationMinutes * 60,
      completedSessions: completedSessions,
    ),
  );

  void refresh() {
    if (_disposed) return;
    if (isRunning && remainingSeconds == 0) {
      _commit(
        FocusState(
          durationMinutes: durationMinutes,
          remainingSeconds: 0,
          completedSessions: completedSessions + 1,
        ),
      );
    } else {
      notifyListeners();
    }
  }

  static void _validate(int minutes) {
    if (minutes < 1 || minutes > 180) {
      throw const FormatException('Escolha de 1 a 180 minutos.');
    }
  }

  void _commit(FocusState state) {
    _state = state;
    store.setFocusState(state);
    _updateTicker();
    if (!_disposed) notifyListeners();
  }

  void _storeChanged() {
    if (identical(store.focusState, _state)) return;
    _state = store.focusState;
    refresh();
    _updateTicker();
  }

  void _updateTicker() {
    _ticker?.cancel();
    _ticker = !_disposed && isRunning
        ? Timer.periodic(const Duration(seconds: 1), (_) => refresh())
        : null;
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    store.removeListener(_storeChanged);
    super.dispose();
  }
}
