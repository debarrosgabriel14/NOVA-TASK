import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/nova_store.dart';

class BackupDialog extends StatefulWidget {
  const BackupDialog({super.key, required this.store});
  final NovaStore store;
  @override
  State<BackupDialog> createState() => _BackupDialogState();
}

class _BackupDialogState extends State<BackupDialog> {
  final input = TextEditingController();
  String feedback = '';
  bool importing = false;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> restore() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Substituir os dados locais?'),
        content: const Text(
          'Tarefas, notas, calendário e foco serão substituídos pelo conteúdo do backup.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Substituir'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await widget.store.importBackup(input.text);
      feedback = widget.store.storageError ?? 'Backup restaurado.';
    } on FormatException catch (e) {
      feedback = 'Backup inválido: ${e.message}';
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Dados e backup'),
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Os dados ficam neste dispositivo. Para guardar uma cópia, copie o texto e salve em um arquivo .json.',
            ),
            const SizedBox(height: 12),
            if (widget.store.storageError != null)
              Text(widget.store.storageError!),
            if (importing)
              TextField(
                controller: input,
                minLines: 4,
                maxLines: 7,
                decoration: const InputDecoration(
                  labelText: 'Cole o backup JSON',
                ),
              )
            else
              SizedBox(
                height: 150,
                child: SingleChildScrollView(
                  child: SelectableText(
                    widget.store.unreadableBackup ??
                        widget.store.exportBackup(),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: importing
                      ? restore
                      : () async {
                          try {
                            await Clipboard.setData(
                              ClipboardData(
                                text:
                                    widget.store.unreadableBackup ??
                                    widget.store.exportBackup(),
                              ),
                            );
                            feedback = 'Backup copiado.';
                          } catch (_) {
                            feedback = 'Selecione e copie o texto do backup.';
                          }
                          if (mounted) setState(() {});
                        },
                  child: Text(importing ? 'Restaurar backup' : 'Copiar backup'),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    importing = !importing;
                    feedback = '';
                  }),
                  child: Text(
                    importing ? 'Ver backup atual' : 'Importar backup',
                  ),
                ),
              ],
            ),
            if (feedback.isNotEmpty) Text(feedback),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Concluir'),
      ),
    ],
  );
}
