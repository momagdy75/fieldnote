/// Hybrid logical clock stamp.
///
/// Phone clocks drift, so wall time alone can't order edits. A stamp combines
/// wall time with a counter, and the node id breaks exact ties, which gives
/// every device the same total order.
class Stamp implements Comparable<Stamp> {
  const Stamp(this.millis, this.counter, this.node);
  final int millis;
  final int counter;
  final String node;

  static const zero = Stamp(0, 0, '');

  @override
  int compareTo(Stamp other) {
    if (millis != other.millis) return millis.compareTo(other.millis);
    if (counter != other.counter) return counter.compareTo(other.counter);
    return node.compareTo(other.node);
  }

  bool operator >(Stamp other) => compareTo(other) > 0;

  @override
  bool operator ==(Object other) => other is Stamp && compareTo(other) == 0;
  @override
  int get hashCode => Object.hash(millis, counter, node);
  @override
  String toString() => '$millis.$counter@$node';
}

class HybridClock {
  HybridClock(this.node, {int Function()? now})
      : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final String node;
  final int Function() _now;
  Stamp _last = Stamp.zero;

  Stamp tick() {
    final wall = _now();
    return _last = wall > _last.millis
        ? Stamp(wall, 0, node)
        : Stamp(_last.millis, _last.counter + 1, node);
  }

  /// Moves past a stamp seen from another device, so later local edits win.
  void observe(Stamp remote) {
    if (remote > _last) _last = remote;
  }
}
