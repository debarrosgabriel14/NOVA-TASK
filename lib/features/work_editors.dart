import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:file_selector/file_selector.dart';

import '../core/work_file.dart';
import '../core/nova_store.dart';

const names = {
  FileKind.document: 'Documento',
  FileKind.sheet: 'Planilha',
  FileKind.code: 'Código',
};
Future<String?> editText(
  BuildContext context,
  String title,
  String initial, {
  int max = 240,
}) async {
  var value = initial;
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: TextFormField(
        initialValue: initial,
        autofocus: true,
        maxLength: max,
        onChanged: (v) => value = v,
        onFieldSubmitted: (v) => Navigator.pop(c, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(c, value),
          child: const Text('Salvar'),
        ),
      ],
    ),
  );
}

void notice(BuildContext c, String s) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(s)));

class WorkEditor extends StatefulWidget {
  const WorkEditor(this.store, this.kind, {super.key});
  final NovaStore store;
  final FileKind? kind;
  @override
  State<WorkEditor> createState() => _WorkEditorState();
}

class _WorkEditorState extends State<WorkEditor> {
  String? selected;
  bool preview = false;
  Future<void> create(FileKind kind) async {
    final n = await editText(context, 'Nome do arquivo', switch (kind) {
      FileKind.document => 'Documento.md',
      FileKind.sheet => 'Planilha.sheet',
      FileKind.code => 'main.dart',
    });
    if (n == null || n.trim().isEmpty || !mounted) return;
    setState(() => selected = widget.store.createFile(n, kind));
  }

  Future<void> importFile() async {
    try {
      final file = await openFile();
      if (file == null) return;
      if (await file.length() > 800000) {
        throw const FormatException('Arquivo muito grande.');
      }
      final body = utf8.decode(await file.readAsBytes());
      if (!mounted) return;
      final name = file.name;
      final ext = name.split('.').last.toLowerCase();
      final kind = ext == 'sheet'
          ? FileKind.sheet
          : [
              'dart',
              'py',
              'js',
              'css',
              'html',
              'json',
              'yaml',
              'cpp',
              'c',
              'ts',
              'java',
              'kt',
              'swift',
              'rs',
            ].contains(ext)
          ? FileKind.code
          : FileKind.document;
      setState(
        () => selected = widget.store.createFile(name, kind, body: body),
      );
    } catch (e) {
      if (mounted) {
        notice(
          context,
          'Importe texto UTF-8 de até 200 mil caracteres ou uma planilha .sheet válida.',
        );
      }
    }
  }

  Future<void> options(String action, WorkFile f) async {
    if (action == 'Copiar conteúdo') {
      try {
        await Clipboard.setData(ClipboardData(text: f.body));
        if (mounted) notice(context, 'Conteúdo copiado.');
      } catch (_) {
        if (mounted) notice(context, 'O sistema bloqueou a cópia.');
      }
      return;
    }
    if (action == 'Exportar arquivo') {
      try {
        final loc = await getSaveLocation(suggestedName: f.name);
        if (loc != null) {
          await XFile.fromData(
            Uint8List.fromList(utf8.encode(f.body)),
            name: f.name,
            mimeType: 'text/plain',
          ).saveTo(loc.path);
        }
      } catch (_) {
        if (mounted) {
          notice(
            context,
            'Use Copiar conteúdo ou Dados e backup para exportar neste sistema.',
          );
        }
      }
      return;
    }
    if (action == 'Duplicar') {
      setState(
        () => selected = widget.store.createFile(f.name, f.kind, body: f.body),
      );
      return;
    }
    if (action == 'Renomear') {
      final name = await editText(context, 'Renomear arquivo', f.name);
      if (name != null && name.trim().isNotEmpty && mounted) {
        widget.store.editFile(f.id, name: name);
      }
      return;
    }
    if (action == 'Excluir') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text('Excluir ${f.name}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Excluir'),
            ),
          ],
        ),
      );
      if (ok == true && mounted) widget.store.deleteFile(f.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.store.files
        .where((f) => widget.kind == null || f.kind == widget.kind)
        .toList();
    final f = all.where((e) => e.id == selected).firstOrNull ?? all.firstOrNull;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Wrap(
          spacing: 6,
          children: [
            if (widget.kind != null)
              ActionChip(
                label: const Text('Novo arquivo'),
                onPressed: () => create(widget.kind!),
              )
            else ...[
              for (final k in FileKind.values)
                ActionChip(
                  label: Text('+ ${names[k]}'),
                  onPressed: () => create(k),
                ),
              ActionChip(
                label: const Text('Importar texto'),
                onPressed: importFile,
              ),
            ],
          ],
        ),
        if (f == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Text(
              'Crie um arquivo para começar. Ele ficará disponível em NOVA Files.',
            ),
          )
        else ...[
          Row(
            children: [
              Expanded(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: f.id,
                  items: [
                    for (final v in all)
                      DropdownMenuItem(
                        value: v.id,
                        child: Text(
                          v.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => setState(() => selected = v),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Opções do arquivo',
                onSelected: (v) => options(v, f),
                itemBuilder: (_) => [
                  for (final a in [
                    'Renomear',
                    'Duplicar',
                    'Copiar conteúdo',
                    'Exportar arquivo',
                    'Excluir',
                  ])
                    PopupMenuItem(value: a, child: Text(a)),
                ],
              ),
            ],
          ),
          if (f.kind == FileKind.sheet)
            SheetEditor(f, widget.store)
          else ...[
            if (f.kind == FileKind.document)
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: const Text('Prévia'),
                    selected: preview,
                    onSelected: (v) => setState(() => preview = v),
                  ),
                  const Text('Use # para títulos e - para listas.'),
                ],
              )
            else
              Text(
                '${f.body.split('\n').length} linha(s) · texto-fonte',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            if (f.kind == FileKind.document && preview)
              for (final line in f.body.split('\n'))
                SelectableText(
                  line.startsWith('# ')
                      ? line.substring(2)
                      : line.startsWith('- ')
                      ? '• ${line.substring(2)}'
                      : line,
                  style: line.startsWith('# ')
                      ? Theme.of(context).textTheme.titleLarge
                      : null,
                )
            else
              _TextBody(key: ValueKey(f.id), file: f, store: widget.store),
          ],
        ],
      ],
    );
  }
}

class _TextBody extends StatefulWidget {
  const _TextBody({required this.file, required this.store, super.key});
  final WorkFile file;
  final NovaStore store;
  @override
  State<_TextBody> createState() => _TextBodyState();
}

class _TextBodyState extends State<_TextBody> {
  late final TextEditingController ctrl = TextEditingController(
    text: widget.file.body,
  );
  @override
  void didUpdateWidget(_TextBody old) {
    super.didUpdateWidget(old);
    if (ctrl.text != widget.file.body) {
      ctrl.value = TextEditingValue(
        text: widget.file.body,
        selection: TextSelection.collapsed(
          offset: ctrl.selection.extentOffset.clamp(0, widget.file.body.length),
        ),
      );
    }
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: ctrl,
    minLines: 8,
    maxLines: 24,
    maxLength: 200000,
    autocorrect: widget.file.kind != FileKind.code,
    enableSuggestions: widget.file.kind != FileKind.code,
    style: TextStyle(
      fontFamily: widget.file.kind == FileKind.code ? 'monospace' : null,
    ),
    decoration: InputDecoration(
      labelText: widget.file.kind == FileKind.code
          ? 'Código-fonte'
          : 'Texto do documento',
      alignLabelWithHint: true,
    ),
    onChanged: (v) => widget.store.editFile(widget.file.id, body: v),
  );
}

class SheetEditor extends StatelessWidget {
  const SheetEditor(this.file, this.store, {super.key});
  final WorkFile file;
  final NovaStore store;
  @override
  Widget build(BuildContext context) {
    final grid = SheetGrid.decode(file.body);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Toque em uma célula para editar. Fórmulas começam com =. Exemplo: =A1+B1*2.',
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Column(
            children: [
              Row(
                children: [
                  const SizedBox(width: 32),
                  for (final c in SheetGrid.columns.split(''))
                    SizedBox(width: 80, child: Center(child: Text(c))),
                ],
              ),
              for (var row = 1; row <= SheetGrid.rows; row++)
                Row(
                  children: [
                    SizedBox(width: 32, child: Text('$row')),
                    for (final c in SheetGrid.columns.split(''))
                      Builder(
                        builder: (context) {
                          final key = '$c$row';
                          return InkWell(
                            onTap: () async {
                              final v = await editText(
                                context,
                                'Célula $key',
                                grid.cells[key] ?? '',
                              );
                              if (v == null || !context.mounted) return;
                              final latest = store.files
                                  .where((f) => f.id == file.id)
                                  .firstOrNull;
                              if (latest == null) return;
                              final g = SheetGrid.decode(latest.body);
                              if (v.isEmpty) {
                                g.cells.remove(key);
                              } else {
                                g.cells[key] = v;
                              }
                              store.editFile(
                                file.id,
                                body: jsonEncode(g.cells),
                              );
                            },
                            child: Container(
                              width: 80,
                              height: 36,
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: const Color(0xFFE0E5ED),
                                ),
                              ),
                              child: Text(
                                grid.value(key),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}
