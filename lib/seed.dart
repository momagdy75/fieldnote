import 'sync/clock.dart';
import 'sync/document.dart';
import 'sync/server.dart';

const checklist = {
  'exits': 'Emergency exits are clear',
  'extinguishers': 'Fire extinguishers are in date',
  'wiring': 'No exposed wiring',
  'scaffold': 'Scaffold tags are signed',
  'helmets': 'Helmets worn on site',
  'spill': 'Spill kit is stocked',
};

void seedServer(SimulatedServer server) {
  var counter = 0;
  for (final MapEntry(key: id, value: title) in checklist.entries) {
    for (final (field, value) in [('title', title), ('result', 'open'), ('note', '')]) {
      server.edit(Change(
        itemId: id,
        field: field,
        value: value,
        stamp: Stamp(1, counter++, 'seed'),
      ));
    }
  }
}
