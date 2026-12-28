import 'document.dart';

class NetworkException implements Exception {
  const NetworkException();
}

/// Server contract: push is idempotent, pull returns everything after a cursor.
abstract interface class SyncServer {
  Future<void> push(List<Change> changes);
  Future<({List<Change> changes, int cursor})> pull(int cursor);
}

/// In-memory server with a switchable network, standing in for a real backend.
class SimulatedServer implements SyncServer {
  SimulatedServer({this.latency = Duration.zero});

  final Duration latency;
  final Document document = Document();
  final List<Change> _log = [];
  bool online = true;

  @override
  Future<void> push(List<Change> changes) async {
    await _roundTrip();
    changes.forEach(edit);
  }

  @override
  Future<({List<Change> changes, int cursor})> pull(int cursor) async {
    await _roundTrip();
    return (changes: _log.sublist(cursor), cursor: _log.length);
  }

  /// Used by the simulated office user, who is always connected.
  void edit(Change change) {
    if (document.apply(change)) _log.add(change);
  }

  Future<void> _roundTrip() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (!online) throw const NetworkException();
  }
}
