/// Random runs of sets and maps against the hash collections of Dart.
///
/// Each step applies one operation to a value made earlier and the same
/// operation to a fresh copy of its model. A model is never changed after its
/// step. A failure names its seed and step.
///
/// Every value is checked when it is made. Checking all of them after every
/// step would take time quadratic in the steps, so all are checked again
/// halfway and at the end. A change to a value lasts, so the last sweep sees it.
library;

import 'dart:collection';
import 'dart:math';

import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

const _seeds = [1, 2, 3];
const _steps = 10000;

/// Elements have the ids from 0 up to this, exclusive.
const _ids = 32;

/// An element that compares by [id] and has the hash code it is given.
final class Item {
  Item(this.id, this.hashCode);

  final int id;

  @override
  final int hashCode;

  @override
  bool operator ==(Object other) => other is Item && other.id == id;

  @override
  String toString() => 'item $id';
}

/// The kinds of element: how each is made from an id, a new object every time.
final Map<String, Object Function(int id)> _kinds = {
  'ordinary elements': (id) => ValueSeq<int>([id]),
  'one hash code for all': (id) => Item(id, 7),
  'four hash codes': (id) => Item(id, id % 4),
};

/// A value of the library with its model.
typedef Pair<V, M> = ({V value, M model});

/// One random run over values of type [V] with models of type [M].
abstract base class Run<V extends Object, M> {
  Run(this.seed, this.make) : random = Random(seed);

  final int seed;
  final Object Function(int id) make;
  final Random random;
  int step = 0;

  /// Every value made so far.
  final List<Pair<V, M>> made = [];

  /// One element for each id, to look up.
  late final List<Object> probes = [for (var i = 0; i < _ids; i++) make(i)];

  Pair<V, M> get empty;

  /// Applies a random operation to [from].
  Pair<V, M> next(Pair<V, M> from);

  /// The value that [model] describes, built at once in reverse order.
  V rebuild(M model);

  bool sameModels(M a, M b);

  /// Compares what is particular to sets or to maps.
  void checkContent(V value, M model);

  void run() {
    made.add(empty);
    checkAll();
    for (step = 1; step <= _steps; step++) {
      final pair = next(earlier());
      check(pair);
      final other = made[random.nextInt(made.length)];
      final same = sameModels(pair.model, other.model);
      require((pair.value == other.value) == same, '== with an earlier value');
      require((other.value == pair.value) == same, '== of an earlier value');
      made.add(pair);
      if (step == _steps ~/ 2 || step == _steps) checkAll();
    }
  }

  /// An earlier value, two times in three one of the last two.
  Pair<V, M> earlier() {
    final among = random.nextInt(3) < 2 ? min(2, made.length) : made.length;
    return made[made.length - 1 - random.nextInt(among)];
  }

  Object draw() => make(random.nextInt(_ids));

  void checkAll() => made.forEach(check);

  void check(Pair<V, M> pair) {
    checkContent(pair.value, pair.model);
    final rebuilt = rebuild(pair.model);
    require(pair.value == rebuilt, '== with a value built at once');
    require(rebuilt == pair.value, '== of a value built at once');
    require(pair.value.hashCode == rebuilt.hashCode, 'hashCode');
  }

  /// Checks that both iterate over the very same objects.
  void checkOrder(Iterable<Object?> actual, Iterable<Object?> expected) {
    final theirs = expected.iterator;
    for (final item in actual) {
      require(theirs.moveNext(), 'iterates too far');
      require(identical(item, theirs.current), 'iterates $item');
    }
    require(!theirs.moveNext(), 'iterates not far enough');
  }

  void require(bool ok, String what) {
    if (!ok) fail('seed $seed, step $step: $what');
  }
}

final class SetRun extends Run<ValueSet<Object>, Set<Object>> {
  SetRun(super.seed, super.make);

  @override
  Pair<ValueSet<Object>, Set<Object>> get empty =>
      (value: ValueSet<Object>.empty(), model: <Object>{});

  @override
  Pair<ValueSet<Object>, Set<Object>> next(
    Pair<ValueSet<Object>, Set<Object>> from,
  ) {
    final (:value, :model) = from;
    final other = earlier();
    final item = draw();
    final single = ValueSet<Object>([item]);
    final copy = LinkedHashSet<Object>.of(model);
    switch (random.nextInt(7)) {
      case 0:
        return (value: value.union(single), model: copy..add(item));
      case 1:
        return (
          value: single.union(value),
          model: <Object>{item}..addAll(model),
        );
      case 2:
        return (
          value: value.union(other.value),
          model: copy..addAll(other.model),
        );
      case 3:
        return (
          value: value.intersection(other.value),
          model: copy..removeWhere((e) => !other.model.contains(e)),
        );
      case 4:
        return (
          value: value.difference(other.value),
          model: copy..removeWhere(other.model.contains),
        );
      case 5:
        return (value: value.difference(single), model: copy..remove(item));
      default:
        final items = [for (var i = random.nextInt(5); i > 0; i--) draw()];
        return (
          value: ValueSet<Object>(items),
          model: LinkedHashSet<Object>.of(items),
        );
    }
  }

  @override
  ValueSet<Object> rebuild(Set<Object> model) =>
      ValueSet<Object>(model.toList().reversed);

  @override
  bool sameModels(Set<Object> a, Set<Object> b) =>
      a.length == b.length && a.containsAll(b);

  @override
  void checkContent(ValueSet<Object> value, Set<Object> model) {
    require(value.length == model.length, 'length ${value.length}');
    checkOrder(value, model);
    for (final probe in probes) {
      require(
        value.contains(probe) == model.contains(probe),
        'contains($probe)',
      );
    }
  }
}

final class MapRun extends Run<ValueMap<Object, int>, Map<Object, int>> {
  MapRun(super.seed, super.make);

  @override
  Pair<ValueMap<Object, int>, Map<Object, int>> get empty =>
      (value: ValueMap<Object, int>.empty(), model: <Object, int>{});

  /// One of few values, so that two maps with the same keys are often equal.
  int drawValue() => random.nextInt(3);

  @override
  Pair<ValueMap<Object, int>, Map<Object, int>> next(
    Pair<ValueMap<Object, int>, Map<Object, int>> from,
  ) {
    final (:value, :model) = from;
    final copy = LinkedHashMap<Object, int>.of(model);
    switch (random.nextInt(5)) {
      case 0 || 1:
        final (key, to) = (draw(), drawValue());
        return (value: value.withEntry(key, to), model: copy..[key] = to);
      case 2 when model.isNotEmpty:
        // Equal to a key that is there, and another object.
        final at = model.keys.elementAt(random.nextInt(model.length));
        final key = probes.firstWhere((probe) => probe == at);
        final to = drawValue();
        return (value: value.withEntry(key, to), model: copy..[key] = to);
      case 3:
        return (value: ValueMap<Object, int>(value.toMap()), model: copy);
      default:
        final entries = <Object, int>{};
        for (var i = random.nextInt(5); i > 0; i--) {
          entries[draw()] = drawValue();
        }
        return (value: ValueMap<Object, int>(entries), model: entries);
    }
  }

  @override
  ValueMap<Object, int> rebuild(Map<Object, int> model) =>
      ValueMap<Object, int>(
        LinkedHashMap<Object, int>.fromEntries(model.entries.toList().reversed),
      );

  @override
  bool sameModels(Map<Object, int> a, Map<Object, int> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

  @override
  void checkContent(ValueMap<Object, int> value, Map<Object, int> model) {
    require(value.length == model.length, 'length ${value.length}');
    checkOrder(value.keys, model.keys);
    checkOrder(value.values, model.values);
    checkOrder(value.entries.map((e) => e.key), model.keys);
    checkOrder(value.entries.map((e) => e.value), model.values);
    for (final probe in probes) {
      require(
        value.containsKey(probe) == model.containsKey(probe),
        'containsKey($probe)',
      );
      require(value.lookup(probe) == model[probe], 'lookup($probe)');
    }
  }
}

void main() {
  const limit = Timeout(Duration(minutes: 2));
  for (final MapEntry(key: kind, value: make) in _kinds.entries) {
    test('a ValueSet behaves as a LinkedHashSet, $kind', () {
      for (final seed in _seeds) {
        SetRun(seed, make).run();
      }
    }, timeout: limit);

    test('a ValueMap behaves as a LinkedHashMap, $kind', () {
      for (final seed in _seeds) {
        MapRun(seed, make).run();
      }
    }, timeout: limit);
  }
}
