import 'clock.dart';

/// One edit to one field of one inspection item.
class Change {
  const Change({
    required this.itemId,
    required this.field,
    required this.value,
    required this.stamp,
  });
  final String itemId;
  final String field;
  final Object? value;
  final Stamp stamp;
}

class FieldValue {
  const FieldValue(this.value, this.stamp);
  final Object? value;
  final Stamp stamp;
}

/// A set of items where every field is a last-writer-wins register.
///
/// Merging per field, not per record, means an inspector's note and an office
/// change to the status of the same item both survive. [apply] is commutative
/// and idempotent, so changes may arrive in any order and more than once.
class Document {
  final Map<String, Map<String, FieldValue>> _items = {};

  Iterable<String> get itemIds => _items.keys;

  T? read<T>(String itemId, String field) => _items[itemId]?[field]?.value as T?;

  Stamp stampOf(String itemId, String field) =>
      _items[itemId]?[field]?.stamp ?? Stamp.zero;

  /// Returns whether the change won.
  bool apply(Change change) {
    final item = _items.putIfAbsent(change.itemId, () => {});
    final current = item[change.field];
    if (current != null && !(change.stamp > current.stamp)) return false;
    item[change.field] = FieldValue(change.value, change.stamp);
    return true;
  }

  Map<String, Map<String, Object?>> snapshot() => {
        for (final MapEntry(key: id, value: fields) in _items.entries)
          id: {for (final f in fields.entries) f.key: f.value.value},
      };
}
