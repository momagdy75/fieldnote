import 'dart:math';

import 'package:fieldnote/sync/clock.dart';
import 'package:fieldnote/sync/document.dart';
import 'package:fieldnote/sync/repository.dart';
import 'package:fieldnote/sync/server.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late SimulatedServer server;
  late InspectionRepository phone;
  late InspectionRepository tablet;

  setUp(() {
    server = SimulatedServer();
    phone = InspectionRepository(server, HybridClock('phone'));
    tablet = InspectionRepository(server, HybridClock('tablet'));
  });

  test('offline edits are readable at once and sent after reconnecting', () async {
    server.online = false;
    phone.write('exits', 'result', 'pass');
    expect(await phone.sync(), isFalse);
    expect(phone.document.read<String>('exits', 'result'), 'pass');
    expect(phone.status, SyncStatus.offline);
    expect(phone.pendingCount, 1);

    server.online = true;
    expect(await phone.sync(), isTrue);
    expect(server.document.read<String>('exits', 'result'), 'pass');
    expect(phone.status, SyncStatus.synced);
  });

  test('edits to different fields of one item both survive', () async {
    phone.write('wiring', 'result', 'fail');
    tablet.write('wiring', 'note', 'Loose cable by the lift');
    await phone.sync();
    await tablet.sync();
    await phone.sync();
    expect(phone.document.snapshot(), tablet.document.snapshot());
    expect(phone.document.read<String>('wiring', 'result'), 'fail');
    expect(phone.document.read<String>('wiring', 'note'), 'Loose cable by the lift');
  });

  test('repeated offline edits of a field are sent once', () {
    phone
      ..write('exits', 'note', 'a')
      ..write('exits', 'note', 'ab')
      ..write('exits', 'note', 'abc');
    expect(phone.pendingCount, 1);
  });

  test('an edit made during a sync stays queued', () async {
    phone.write('exits', 'result', 'pass');
    final running = phone.sync();
    phone.write('exits', 'result', 'fail');
    await running;
    expect(phone.pendingCount, 1);
    await phone.sync();
    expect(server.document.read<String>('exits', 'result'), 'fail');
  });

  test('a slow local clock still wins after seeing a newer remote edit', () async {
    final slow = InspectionRepository(server, HybridClock('slow', now: () => 10));
    server.edit(const Change(
        itemId: 'a', field: 'note', value: 'remote', stamp: Stamp(5000, 0, 'office')));
    await slow.sync();
    slow.write('a', 'note', 'local');
    expect(slow.document.read<String>('a', 'note'), 'local');
  });

  test('merging is independent of order and of duplicates', () {
    final random = Random(1);
    final changes = [
      for (var i = 0; i < 60; i++)
        Change(
          itemId: 'item${random.nextInt(3)}',
          field: 'field${random.nextInt(3)}',
          value: i,
          stamp: Stamp(random.nextInt(8), i, 'n${random.nextInt(3)}'),
        ),
    ];
    Map<String, Map<String, Object?>> merge(List<Change> order) {
      final document = Document();
      order.forEach(document.apply);
      return document.snapshot();
    }

    final expected = merge(changes);
    for (var round = 0; round < 25; round++) {
      final shuffled = [...changes, ...changes.take(20)]..shuffle(random);
      expect(merge(shuffled), expected);
    }
  });
}
