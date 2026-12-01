import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/assistant_engine.dart';
import '../core/focus_controller.dart';
import '../core/nova_store.dart';
import '../core/tool_id.dart';
import '../features/feature_factory.dart';
import 'tool_metadata.dart';
import 'window_controller.dart';
import 'backup_dialog.dart';

class DesktopShell extends StatefulWidget {
  const DesktopShell({super.key, required this.store, required this.focus});
  final NovaStore store;
  final FocusController focus;
  @override
  State<DesktopShell> createState() => _DesktopShellState();
}

class _DesktopShellState extends State<DesktopShell>
    with WidgetsBindingObserver {
  final WindowController windows = WindowController();
  bool _firstLayout = true;
  bool _compact = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    windows.open(ToolId.notes);
    windows.open(ToolId.tasks);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.focus.refresh();
    if (state != AppLifecycleState.resumed) unawaited(widget.store.flush());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    windows.dispose();
    super.dispose();
  }

  void _reply(AssistantReply reply) {
    for (final tool in reply.openTools) {
      windows.open(tool);
    }
    if (reply.split && !_compact) windows.split(tools: reply.openTools);
    if (reply.split && _compact) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Ferramentas abertas. Em telas pequenas, alterne pela barra inferior.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
          windows.open(ToolId.assistant),
      const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () =>
          windows.open(ToolId.assistant),
    },
    child: Focus(
      autofocus: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          _compact = constraints.maxWidth < 760;
          final wide = constraints.maxWidth >= 1100;
          return AnimatedBuilder(
            animation: Listenable.merge([windows, widget.store]),
            builder: (context, _) {
              return Scaffold(
                body: SafeArea(
                  child: Row(
                    children: [
                      if (!_compact) _sidebar(wide),
                      Expanded(
                        child: Column(
                          children: [
                            _header(),
                            if (widget.store.storageError != null)
                              _storageWarning(),
                            if (!_compact) _workspaceHeading(),
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  _compact ? 10 : 24,
                                  _compact ? 8 : 0,
                                  _compact ? 10 : 24,
                                  12,
                                ),
                                child: LayoutBuilder(
                                  builder: (context, box) {
                                    final size = Size(
                                      box.maxWidth,
                                      box.maxHeight,
                                    );
                                    if (size != windows.size && !size.isEmpty) {
                                      WidgetsBinding.instance
                                          .addPostFrameCallback((_) {
                                            if (!mounted) return;
                                            windows.setSize(size);
                                            if (_firstLayout) {
                                              _firstLayout = false;
                                              if (!_compact) {
                                                windows.split(
                                                  tools: [
                                                    ToolId.tasks,
                                                    ToolId.notes,
                                                  ],
                                                );
                                              }
                                            }
                                          });
                                    }
                                    return _desktop(size);
                                  },
                                ),
                              ),
                            ),
                            _taskbar(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    ),
  );

  Widget _sidebar(bool wide) => Container(
    width: wide ? 208 : 76,
    decoration: const BoxDecoration(color: Color(0xFF14243D)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(wide ? 24 : 18, 28, 16, 32),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF8295FF), Color(0xFF5269DF)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.layers_rounded,
                  color: Colors.white,
                  size: 25,
                ),
              ),
              if (wide)
                const Padding(
                  padding: EdgeInsets.only(left: 12),
                  child: Text(
                    'NOVA',
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (wide)
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 0, 12),
            child: Text(
              'FERRAMENTAS',
              style: TextStyle(
                fontSize: 10,
                color: Color(0xFF8293AE),
                fontWeight: FontWeight.w600,
                letterSpacing: 1.7,
              ),
            ),
          ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (final tool in ToolId.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Tooltip(
                    message: tool.label,
                    child: Material(
                      color: windows.active == tool
                          ? const Color(0xFF293C5B)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => windows.open(tool),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 15,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                tool.icon,
                                color: windows.active == tool
                                    ? const Color(0xFFB1BEFF)
                                    : const Color(0xFF8E9FB9),
                                size: 23,
                              ),
                              if (wide) ...[
                                const SizedBox(width: 13),
                                Expanded(
                                  child: Text(
                                    tool.label,
                                    style: TextStyle(
                                      color: windows.active == tool
                                          ? Colors.white
                                          : const Color(0xFFBAC5D6),
                                      fontWeight: FontWeight.w500,
                                      fontSize: 13,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                              if (wide && windows.find(tool) != null) ...[
                                const SizedBox(width: 4),
                                Container(
                                  width: 5,
                                  height: 5,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF8DA4FF),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (wide)
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1D304D),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.cloud_off_outlined,
                  size: 20,
                  color: Color(0xFF95CABC),
                ),
                SizedBox(height: 10),
                Text(
                  'Comandos locais',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Ctrl+K abre o assistente. Digite ajuda para ver os comandos.',
                  style: TextStyle(
                    color: Color(0xFF95A8C2),
                    fontSize: 11,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Tooltip(
            message: 'Backup e informações',
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: _backup,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.settings_outlined,
                      color: Color(0xFF8E9FB9),
                      size: 21,
                    ),
                    if (wide)
                      const Flexible(
                        child: Padding(
                          padding: EdgeInsets.only(left: 12),
                          child: Text(
                            'Dados e backup',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Color(0xFFBAC5D6),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  void _backup() => showDialog<void>(
    context: context,
    builder: (_) => BackupDialog(store: widget.store),
  );

  Widget _header() => Container(
    height: _compact ? 66 : 76,
    padding: EdgeInsets.symmetric(horizontal: _compact ? 16 : 28),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(bottom: BorderSide(color: Color(0xFFE7EBF2))),
    ),
    child: Row(
      children: [
        if (_compact) ...[
          const Icon(Icons.layers_rounded, color: Color(0xFF5069E8)),
          const SizedBox(width: 8),
        ],
        Text(
          _compact ? 'NOVA Task' : 'NOVA Desktop',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Color(0xFF172B4D),
          ),
        ),
        const Spacer(),
        if (!_compact)
          Text(
            _dateLabel(),
            style: const TextStyle(color: Color(0xFF7B879C), fontSize: 12),
          ),
        if (!_compact) const SizedBox(width: 24),
        Tooltip(
          message: 'Dados salvos neste dispositivo. Para sincronizar, abra NOVA Connect.',
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF5F0),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.circle, color: Color(0xFF4D9D7C), size: 6),
                const SizedBox(width: 7),
                Text(
                  widget.store.isSaving
                      ? 'Salvando…'
                      : widget.store.storageError != null
                      ? 'Revisar dados'
                      : 'Local',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF3F8069),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'Dados e backup',
          onPressed: _backup,
          icon: const Icon(Icons.tune_rounded, size: 20),
        ),
      ],
    ),
  );

  String _dateLabel() {
    final now = DateTime.now();
    const months = [
      'janeiro',
      'fevereiro',
      'março',
      'abril',
      'maio',
      'junho',
      'julho',
      'agosto',
      'setembro',
      'outubro',
      'novembro',
      'dezembro',
    ];
    return '${now.day} de ${months[now.month - 1]}';
  }

  Widget _storageWarning() => Container(
    width: double.infinity,
    color: const Color(0xFFFFEFD1),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Row(
      children: [
        const Icon(Icons.warning_amber_rounded, size: 20),
        const SizedBox(width: 8),
        const Expanded(
          child: Text(
            'Não foi possível salvar ou ler os dados. Abra Dados e backup.',
            style: TextStyle(fontSize: 12),
          ),
        ),
        TextButton(onPressed: _backup, child: const Text('Abrir')),
      ],
    ),
  );

  Widget _workspaceHeading() => Padding(
    padding: const EdgeInsets.fromLTRB(26, 24, 24, 20),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Minhas janelas',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF172B4D),
                  letterSpacing: -.7,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                '${widget.store.tasks.where((t) => !t.done).length} pendentes  ·  ${widget.store.notes.length} no bloco de notas',
                style: const TextStyle(fontSize: 12, color: Color(0xFF7C899C)),
              ),
            ],
          ),
        ),
        Tooltip(
          message: 'Organizar as duas janelas mais recentes lado a lado',
          child: IconButton.filledTonal(
            onPressed: windows.visible.length >= 2
                ? () => windows.split()
                : null,
            icon: const Icon(Icons.vertical_split_outlined, size: 20),
          ),
        ),
        const SizedBox(width: 6),
        Tooltip(
          message: 'Restaurar e organizar todas as janelas',
          child: IconButton(
            onPressed: windows.cascade,
            icon: const Icon(Icons.dashboard_customize_outlined, size: 20),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: () => windows.open(ToolId.assistant),
          icon: const Icon(Icons.auto_awesome_outlined, size: 16),
          label: const Text('Assistente', style: TextStyle(fontSize: 12)),
        ),
      ],
    ),
  );

  Widget _desktop(Size size) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: ColoredBox(
      color: const Color(0xFFEFF2F7),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _DotsPainter())),
          if (windows.visible.isEmpty) Positioned.fill(child: _emptyDesktop()),
          for (final window in windows.windows) _positionedWindow(window, size),
        ],
      ),
    ),
  );

  Widget _emptyDesktop() => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.space_dashboard_outlined,
            size: 50,
            color: Color(0xFF9CAAC0),
          ),
          const SizedBox(height: 18),
          const Text(
            'Seu espaço está livre',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Abra uma ferramenta e comece pelo que importa.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final tool in ToolId.values)
                ActionChip(
                  avatar: Icon(tool.icon, size: 18, color: tool.color),
                  label: Text(tool.label),
                  onPressed: () => windows.open(tool),
                ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _positionedWindow(ToolWindow w, Size size) {
    final hidden = w.minimized || (_compact && windows.active != w.tool);
    final rect = _compact ? Offset.zero & size : w.bounds;
    return Positioned(
      key: ValueKey(w.tool),
      left: rect.left,
      top: rect.top,
      width: rect.width,
      height: rect.height,
      child: Offstage(
        offstage: hidden,
        child: Listener(
          onPointerDown: (_) => windows.activate(w.tool),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: windows.active == w.tool
                    ? const Color(0xFFBBC7EE)
                    : const Color(0xFFDCE2ED),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF233C65).withValues(alpha: .08),
                  blurRadius: 24,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Stack(
                children: [
                  Column(
                    children: [
                      _windowHeader(w),
                      const Divider(height: 1),
                      Expanded(
                        child: buildToolContent(
                          w.tool,
                          store: widget.store,
                          focus: widget.focus,
                          onAssistantReply: _reply,
                        ),
                      ),
                    ],
                  ),
                  if (!_compact && !w.maximized)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: MouseRegion(
                        cursor: SystemMouseCursors.resizeDownRight,
                        child: GestureDetector(
                          key: ValueKey('resize-${w.tool.name}'),
                          behavior: HitTestBehavior.opaque,
                          onPanUpdate: (d) => windows.resize(w.tool, d.delta),
                          child: const SizedBox(
                            width: 23,
                            height: 23,
                            child: Align(
                              alignment: Alignment.bottomRight,
                              child: Icon(
                                Icons.south_east_rounded,
                                size: 14,
                                color: Color(0xFFA8B3C6),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _windowHeader(ToolWindow w) => Container(
    height: 49,
    color: const Color(0xFFFCFCFE),
    padding: const EdgeInsets.only(left: 14, right: 4),
    child: Row(
      children: [
        Expanded(
          child: GestureDetector(
            key: ValueKey('drag-${w.tool.name}'),
            behavior: HitTestBehavior.opaque,
            onPanUpdate: _compact ? null : (d) => windows.move(w.tool, d.delta),
            onDoubleTap: _compact ? null : () => windows.maximize(w.tool),
            child: MouseRegion(
              cursor: _compact
                  ? SystemMouseCursors.basic
                  : SystemMouseCursors.move,
              child: SizedBox(
                height: 49,
                child: Row(
                  children: [
                    Icon(w.tool.icon, size: 19, color: w.tool.color),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        w.tool.label,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        _windowButton(
          'Minimizar ${w.tool.label}',
          Icons.remove_rounded,
          () => windows.minimize(w.tool),
        ),
        if (!_compact)
          _windowButton(
            w.maximized
                ? 'Restaurar ${w.tool.label}'
                : 'Maximizar ${w.tool.label}',
            w.maximized ? Icons.filter_none_rounded : Icons.crop_square_rounded,
            () => windows.maximize(w.tool),
          ),
        _windowButton(
          'Fechar ${w.tool.label}',
          Icons.close_rounded,
          () => windows.close(w.tool),
        ),
      ],
    ),
  );

  Widget _windowButton(String tooltip, IconData icon, VoidCallback action) =>
      IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 32, minHeight: 38),
        visualDensity: VisualDensity.compact,
        onPressed: action,
        icon: Icon(icon, size: 16),
      );

  Widget _taskbar() => Container(
    height: _compact ? 66 : 64,
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: Color(0xFFE7EBF2))),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Row(
      children: [
        Tooltip(
          message: 'Abrir ferramentas',
          child: IconButton.filledTonal(
            onPressed: _launcher,
            icon: const Icon(Icons.apps_rounded, size: 22),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final w in windows.windows)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Tooltip(
                      message:
                          '${w.tool.label}${w.minimized ? ' · minimizada' : ''}',
                      child: ActionChip(
                        backgroundColor: windows.active == w.tool
                            ? const Color(0xFFEDF0FF)
                            : Colors.white,
                        side: BorderSide(
                          color: windows.active == w.tool
                              ? const Color(0xFFCFD8FB)
                              : const Color(0xFFE9EDF3),
                        ),
                        avatar: Icon(
                          w.tool.icon,
                          size: 18,
                          color: w.tool.color,
                        ),
                        label: Text(
                          w.tool.label,
                          style: TextStyle(
                            fontSize: 12,
                            color: w.minimized
                                ? const Color(0xFF9AA5B6)
                                : const Color(0xFF344563),
                          ),
                        ),
                        onPressed: () => windows.open(w.tool),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (!_compact)
          const Padding(
            padding: EdgeInsets.only(left: 12, right: 8),
            child: Text(
              'NOVA Task  /  MVP 0.3',
              style: TextStyle(color: Color(0xFFA0AABB), fontSize: 10),
            ),
          ),
      ],
    ),
  );

  void _launcher() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        children: [
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'Abrir ferramenta',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
          for (final tool in ToolId.values)
            ListTile(
              leading: Icon(tool.icon, color: tool.color),
              title: Text(tool.productName),
              subtitle: Text(tool.caption),
              trailing: const Icon(Icons.arrow_forward_rounded, size: 18),
              onTap: () {
                Navigator.pop(context);
                windows.open(tool);
              },
            ),
        ],
      ),
    ),
  );
}

class _DotsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFDAE1EB);
    for (double x = 16; x < size.width; x += 24) {
      for (double y = 16; y < size.height; y += 24) {
        canvas.drawCircle(Offset(x, y), .8, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
