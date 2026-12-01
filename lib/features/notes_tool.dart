import 'package:material_ui/material_ui.dart';

import '../core/models.dart';
import '../core/nova_store.dart';
import 'feature_support.dart';

class NotesTool extends StatefulWidget {
  const NotesTool({required this.store, super.key});
  final NovaStore store;
  @override
  State<NotesTool> createState() => _NotesToolState();
}

class _NotesToolState extends State<NotesTool> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  String? _selectedId;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _select(NoteItem? note) {
    _selectedId = note?.id;
    _title.text = note?.title ?? '';
    _body.text = note?.body ?? '';
  }

  void _newNote() {
    final id = widget.store.addNote(title: 'Nova anotação');
    setState(
      () => _select(widget.store.notes.firstWhere((note) => note.id == id)),
    );
  }

  Future<void> _delete(NoteItem note) async {
    if (await confirmRemoval(
      context,
      title: 'Excluir anotação?',
      message: '“${note.title}” será removida deste dispositivo.',
    )) {
      if (!mounted) return;
      widget.store.deleteNote(note.id);
      setState(() => _select(widget.store.notes.firstOrNull));
    }
  }

  @override
  Widget build(BuildContext context) {
    final notes = widget.store.notes;
    if (!notes.any((note) => note.id == _selectedId)) {
      _select(notes.firstOrNull);
    }
    final note = notes.where((note) => note.id == _selectedId).firstOrNull;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: notes.isEmpty
                    ? const Text(
                        'Bloco de notas',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: novaInk,
                        ),
                      )
                    : DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value: _selectedId,
                          borderRadius: BorderRadius.circular(16),
                          items: notes
                              .map(
                                (note) => DropdownMenuItem(
                                  value: note.id,
                                  child: Text(
                                    note.title.isEmpty
                                        ? 'Sem título'
                                        : note.title,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) => setState(
                            () => _select(
                              notes.firstWhere((note) => note.id == value),
                            ),
                          ),
                        ),
                      ),
              ),
              IconButton(
                onPressed: _newNote,
                tooltip: 'Nova anotação',
                icon: const Icon(
                  Icons.note_add_outlined,
                  color: novaBlue,
                  size: 21,
                ),
              ),
              if (note != null)
                IconButton(
                  onPressed: () => _delete(note),
                  tooltip: 'Excluir anotação',
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 20,
                    color: novaMuted,
                  ),
                ),
            ],
          ),
          const Divider(height: 18, color: novaBorder),
          if (note == null)
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const FeatureEmpty(
                      icon: Icons.edit_note,
                      title: 'Espaço para pensar.',
                      message: 'Guarde ideias, listas e rascunhos. As alterações são salvas automaticamente neste dispositivo.',
                    ),
                    FilledButton.icon(
                      onPressed: _newNote,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Criar anotação'),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            TextField(
              controller: _title,
              maxLength: 200,
              decoration: const InputDecoration(
                hintText: 'Título',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                filled: false,
                contentPadding: EdgeInsets.zero,
                counterText: '',
                isDense: true,
              ),
              style: const TextStyle(
                fontSize: 23,
                color: novaInk,
                fontWeight: FontWeight.w700,
                letterSpacing: -.5,
              ),
              onChanged: (value) =>
                  widget.store.updateNote(note.id, title: value),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: TextField(
                controller: _body,
                expands: true,
                minLines: null,
                maxLines: null,
                maxLength: 200000,
                textAlignVertical: TextAlignVertical.top,
                decoration: const InputDecoration(
                  hintText:
                      'Comece a escrever...\nUma boa ideia pode começar aqui.',
                  counterText: '',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                ),
                style: const TextStyle(
                  fontSize: 14,
                  color: novaInk,
                  height: 1.7,
                ),
                onChanged: (value) =>
                    widget.store.updateNote(note.id, body: value),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.lock_outline, size: 12, color: novaMuted),
                const SizedBox(width: 5),
                const Expanded(
                  child: Text(
                    'Salvamento local automático',
                    style: TextStyle(fontSize: 10, color: novaMuted),
                  ),
                ),
                Text(
                  '${_body.text.length} caracteres',
                  style: const TextStyle(fontSize: 10, color: novaMuted),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
