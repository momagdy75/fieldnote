import 'package:flutter/material.dart';

import '../sync/clock.dart';
import '../sync/document.dart';
import '../sync/repository.dart';
import '../sync/server.dart';

const paper = Color(0xFFF2F5F9);
const navy = Color(0xFF16324F);
const blue = Color(0xFF2468C9);
const pass = Color(0xFF1C7C54);
const fail = Color(0xFFC0392B);

class InspectionScreen extends StatefulWidget {
  const InspectionScreen({
    super.key,
    required this.repository,
    required this.server,
    required this.officeClock,
  });

  final InspectionRepository repository;
  final SimulatedServer server;
  final HybridClock officeClock;

  @override
  State<InspectionScreen> createState() => _InspectionScreenState();
}

class _InspectionScreenState extends State<InspectionScreen> {
  InspectionRepository get repo => widget.repository;

  @override
  void initState() {
    super.initState();
    repo.sync();
  }

  void _setOnline(bool value) {
    setState(() => widget.server.online = value);
    if (value) repo.sync();
  }

  void _write(String id, String field, Object? value) {
    repo.write(id, field, value);
    if (widget.server.online) repo.sync();
  }

  /// Simulates a colleague in the office editing the same record.
  void _officeEdit() {
    widget.server.edit(Change(
      itemId: 'wiring',
      field: 'note',
      value: 'Office: electrician booked for 9:00',
      stamp: widget.officeClock.tick(),
    ));
    if (widget.server.online) repo.sync();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('The office added a note to "No exposed wiring"'),
    ));
  }

  Future<void> _editNote(String id) async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => _NoteDialog(initial: repo.document.read<String>(id, 'note') ?? ''),
    );
    if (text != null) _write(id, 'note', text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: repo,
          builder: (context, _) {
            final ids = repo.document.itemIds.toList();
            final done = ids
                .where((id) => repo.document.read<String>(id, 'result') != 'open')
                .length;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 580),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const Text('Site inspection',
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text('$done of ${ids.length} checks done'),
                    const SizedBox(height: 16),
                    _SyncBar(
                      status: repo.status,
                      pending: repo.pendingCount,
                      online: widget.server.online,
                      onOnlineChanged: _setOnline,
                    ),
                    const SizedBox(height: 8),
                    for (final id in ids)
                      _CheckItem(
                        title: repo.document.read<String>(id, 'title') ?? id,
                        result: repo.document.read<String>(id, 'result') ?? 'open',
                        note: repo.document.read<String>(id, 'note') ?? '',
                        pending: repo.isPending(id),
                        onResult: (value) => _write(id, 'result', value),
                        onNote: () => _editNote(id),
                      ),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: _officeEdit,
                      child: const Text('Simulate an office edit'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SyncBar extends StatelessWidget {
  const _SyncBar({
    required this.status,
    required this.pending,
    required this.online,
    required this.onOnlineChanged,
  });

  final SyncStatus status;
  final int pending;
  final bool online;
  final ValueChanged<bool> onOnlineChanged;

  @override
  Widget build(BuildContext context) {
    final waiting = '$pending ${pending == 1 ? 'change' : 'changes'} saved on this phone';
    final message = !online
        ? (pending == 0 ? 'Working offline' : 'Offline. $waiting')
        : switch (status) {
            SyncStatus.syncing => 'Syncing',
            SyncStatus.synced => 'Everything is synced',
            _ => waiting,
          };
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      decoration: BoxDecoration(
        color: online ? const Color(0xFFDCE8F8) : const Color(0xFFFFE9C7),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(online ? Icons.cloud_done_outlined : Icons.cloud_off_outlined, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
          const Text('Network'),
          Switch(value: online, onChanged: onOnlineChanged),
        ],
      ),
    );
  }
}

class _CheckItem extends StatelessWidget {
  const _CheckItem({
    required this.title,
    required this.result,
    required this.note,
    required this.pending,
    required this.onResult,
    required this.onNote,
  });

  final String title;
  final String result;
  final String note;
  final bool pending;
  final ValueChanged<String> onResult;
  final VoidCallback onNote;

  @override
  Widget build(BuildContext context) {
    Widget choice(String value, String label, Color color) {
      final selected = result == value;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          showCheckmark: false,
          selectedColor: color,
          labelStyle: TextStyle(color: selected ? Colors.white : navy),
          onSelected: (_) => onResult(selected ? 'open' : value),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFD5DEE8))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
              if (pending)
                const Tooltip(
                  message: 'Waiting to sync',
                  child: Icon(Icons.schedule, size: 18, color: Color(0xFF9A6700)),
                ),
            ],
          ),
          if (note.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 4), child: Text(note)),
          const SizedBox(height: 8),
          Row(
            children: [
              choice('pass', 'Pass', pass),
              choice('fail', 'Fail', fail),
              const Spacer(),
              TextButton(
                onPressed: onNote,
                child: Text(note.isEmpty ? 'Add note' : 'Edit note'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog({required this.initial});
  final String initial;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Note'),
        content: TextField(controller: _text, autofocus: true, maxLines: 3),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, _text.text.trim()),
            child: const Text('Save note'),
          ),
        ],
      );
}
