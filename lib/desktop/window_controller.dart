import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/tool_id.dart';

class ToolWindow {
  ToolWindow(this.tool, this.bounds);
  final ToolId tool;
  Rect bounds;
  Rect? restoreBounds;
  bool minimized = false;
  bool maximized = false;
}

/// Owns the internal desktop only; never controls other operating-system apps.
class WindowController extends ChangeNotifier {
  final List<ToolWindow> _windows = [];
  Size _size = const Size(1100, 650);
  List<ToolWindow> get windows => List.unmodifiable(_windows);
  List<ToolWindow> get visible => _windows.where((w) => !w.minimized).toList();
  ToolId? get active => visible.isEmpty ? null : visible.last.tool;
  Size get size => _size;
  ToolWindow? find(ToolId tool) {
    for (final window in _windows) {
      if (window.tool == tool) return window;
    }
    return null;
  }

  void setSize(Size value) {
    if (value == _size || value.isEmpty) return;
    _size = value;
    for (final w in _windows) {
      w.bounds = w.maximized ? Offset.zero & _size : _clamp(w.bounds);
    }
    notifyListeners();
  }

  Rect _clamp(Rect rect) {
    final width = rect.width
        .clamp(math.min(300.0, _size.width), _size.width)
        .toDouble();
    final height = rect.height
        .clamp(math.min(240.0, _size.height), _size.height)
        .toDouble();
    return Rect.fromLTWH(
      rect.left.clamp(0.0, math.max(0.0, _size.width - width)),
      rect.top.clamp(0.0, math.max(0.0, _size.height - height)),
      width,
      height,
    );
  }

  void open(ToolId tool) {
    final existing = find(tool);
    if (existing != null) {
      existing.minimized = false;
      _windows.remove(existing);
      _windows.add(existing);
    } else {
      final offset = (_windows.length % 6) * 30.0;
      _windows.add(
        ToolWindow(
          tool,
          _clamp(
            Rect.fromLTWH(
              24 + offset,
              22 + offset,
              tool == ToolId.calendar ? 440 : 420,
              tool == ToolId.focus ? 430 : 490,
            ),
          ),
        ),
      );
    }
    notifyListeners();
  }

  void activate(ToolId tool) {
    if (active == tool) return;
    final w = find(tool);
    if (w == null) return;
    w.minimized = false;
    _windows.remove(w);
    _windows.add(w);
    notifyListeners();
  }

  void close(ToolId tool) {
    _windows.removeWhere((w) => w.tool == tool);
    notifyListeners();
  }

  void minimize(ToolId tool) {
    find(tool)?.minimized = true;
    notifyListeners();
  }

  void move(ToolId tool, Offset delta) {
    final w = find(tool);
    if (w == null || w.maximized) return;
    w.bounds = _clamp(w.bounds.shift(delta));
    notifyListeners();
  }

  void resize(ToolId tool, Offset delta) {
    final w = find(tool);
    if (w == null || w.maximized) return;
    w.bounds = _clamp(
      Rect.fromLTWH(
        w.bounds.left,
        w.bounds.top,
        (w.bounds.width + delta.dx).clamp(
          300,
          math.max(300, _size.width - w.bounds.left),
        ),
        (w.bounds.height + delta.dy).clamp(
          240,
          math.max(240, _size.height - w.bounds.top),
        ),
      ),
    );
    notifyListeners();
  }

  void maximize(ToolId tool) {
    final w = find(tool);
    if (w == null) return;
    if (w.maximized) {
      w.bounds = _clamp(
        w.restoreBounds ?? const Rect.fromLTWH(24, 24, 420, 490),
      );
      w.maximized = false;
    } else {
      w.restoreBounds = w.bounds;
      w.bounds = Offset.zero & _size;
      w.maximized = true;
    }
    activate(tool);
    notifyListeners();
  }

  bool split({List<ToolId>? tools}) {
    if (_size.width < 640 || _size.height < 240) return false;
    final selected = tools == null
        ? visible.reversed.take(2).toList().reversed.toList()
        : tools.map(find).whereType<ToolWindow>().take(2).toList();
    if (selected.length < 2) return false;
    for (final w in _windows) {
      w.minimized = !selected.contains(w);
    }
    const gap = 14.0;
    final width = (_size.width - gap) / 2;
    for (var i = 0; i < selected.length; i++) {
      final w = selected[i];
      w.minimized = false;
      w.maximized = false;
      w.bounds = Rect.fromLTWH(i * (width + gap), 0, width, _size.height);
    }
    notifyListeners();
    return true;
  }

  void cascade() {
    for (var i = 0; i < _windows.length; i++) {
      final w = _windows[i];
      w.minimized = false;
      w.maximized = false;
      w.bounds = _clamp(
        Rect.fromLTWH(
          20 + i * 32,
          16 + i * 26,
          math.min(440, _size.width * .65),
          math.min(490, _size.height - 30),
        ),
      );
    }
    notifyListeners();
  }
}
