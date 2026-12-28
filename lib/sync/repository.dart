import 'package:flutter/foundation.dart';

import 'clock.dart';
import 'document.dart';
import 'server.dart';

enum SyncStatus { synced, pending, syncing, offline }

/// Local-first store. Reads and writes never wait for the network: an edit is
/// applied at once and queued in the outbox until the server confirms it.
class InspectionRepository extends ChangeNotifier {
  InspectionRepository(this._server, this._clock);

  final SyncServer _server;
  final HybridClock _clock;
  final Document document = Document();
  final List<Change> _outbox = [];
  int _cursor = 0;
  bool _syncing = false;
  bool _failed = false;

  int get pendingCount => _outbox.length;

  SyncStatus get status {
    if (_syncing) return SyncStatus.syncing;
    if (_failed) return SyncStatus.offline;
    return _outbox.isEmpty ? SyncStatus.synced : SyncStatus.pending;
  }

  bool isPending(String itemId) => _outbox.any((c) => c.itemId == itemId);

  void write(String itemId, String field, Object? value) {
    final change = Change(
      itemId: itemId,
      field: field,
      value: value,
      stamp: _clock.tick(),
    );
    document.apply(change);
    // Only the newest queued edit of a field needs to be sent.
    _outbox.removeWhere((c) => c.itemId == itemId && c.field == field);
    _outbox.add(change);
    notifyListeners();
  }

  Future<bool> sync() async {
    if (_syncing) return false;
    _syncing = true;
    notifyListeners();
    try {
      final batch = List.of(_outbox);
      if (batch.isNotEmpty) await _server.push(batch);
      // Edits made while the push was in flight stay queued.
      _outbox.removeWhere(batch.contains);
      final result = await _server.pull(_cursor);
      for (final change in result.changes) {
        _clock.observe(change.stamp);
        document.apply(change);
      }
      _cursor = result.cursor;
      _failed = false;
      return true;
    } on NetworkException {
      _failed = true;
      return false;
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }
}
