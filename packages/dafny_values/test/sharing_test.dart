/// Values share storage; these tests try to catch one changing because of it.
///
/// The random test compares every value with a model that copies always. A
/// failure names its seed; `_run(seed)` repeats it alone.
library;

import 'dart:math';

import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

/// What a value must be. A model is a plain list that is never changed and
/// never shared, and uses nothing of the library but [build].
sealed class Model {
  /// How the value prints. It shows the iteration order at every depth, so it
  /// also tells apart equal elements that were built in different orders.
  late final String text = switch (this) {
    Atom(:final value) => '$value',
    SeqModel(:final items) => '[${items.map((m) => m.text).join(', ')}]',
    SetModel(:final items) => '{${items.map((m) => m.text).join(', ')}}',
    MapModel(:final items) =>
      '{${items.map((e) => '${e.$1.text}: ${e.$2.text}').join(', ')}}',
  };

  /// A text that two models share exactly when their values are equal.
  late final String canonical = switch (this) {
    Atom(:final value) => value is String ? "'$value'" : '$value',
    SeqModel(:final items) => 'seq(${items.map((m) => m.canonical).join(',')})',
    SetModel(:final items) => 'set(${_sorted(items.map((m) => m.canonical))})',
    MapModel(:final items) =>
      'map(${_sorted(items.map((e) => '${e.$1.canonical}=>${e.$2.canonical}'))})',
  };

  static String _sorted(Iterable<String> parts) =>
      (parts.toList()..sort()).join(',');

  /// The value, built at once and sharing nothing.
  Object? build() => switch (this) {
    Atom(:final value) => value,
    SeqModel(:final items) => ValueSeq<Object?>([
      for (final m in items) m.build(),
    ]),
    SetModel(:final items) => ValueSet<Object?>([
      for (final m in items) m.build(),
    ]),
    MapModel(:final items) => ValueMap<Object?, Object?>({
      for (final (k, v) in items) k.build(): v.build(),
    }),
  };
}

final class Atom extends Model {
  Atom(this.value);
  final Object? value;
}

final class SeqModel extends Model {
  SeqModel(this.items);
  final List<Model> items;
}

final class SetModel extends Model {
  /// Keeps the first of equal elements.
  SetModel(Iterable<Model> all) : items = [] {
    for (final m in all) {
      if (!has(m)) items.add(m);
    }
  }
  final List<Model> items;
  bool has(Model m) => items.any((i) => i.canonical == m.canonical);
}

final class MapModel extends Model {
  /// Keeps the first of equal keys, with the last value.
  MapModel(Iterable<(Model, Model)> all) : items = [] {
    for (final (k, v) in all) {
      final at = find(k);
      if (at < 0) {
        items.add((k, v));
      } else {
        items[at] = (items[at].$1, v);
      }
    }
  }
  final List<(Model, Model)> items;
  int find(Model key) =>
      items.indexWhere((e) => e.$1.canonical == key.canonical);
}

typedef Seq = ValueSeq<Object?>;
typedef VSet = ValueSet<Object?>;
typedef VMap = ValueMap<Object?, Object?>;

/// A value of the library with its model.
typedef Pair<V, M extends Model> = ({V value, M model});

/// An iteration that is under way, with the texts it must still give.
final class Walk {
  Walk(Iterable<Object?> items, this.expected) : iterator = items.iterator;
  final Iterator<Object?> iterator;
  final List<String> expected;
  int next = 0;
}

String _show(Object? item) =>
    item is MapEntry ? '${_show(item.key)}: ${_show(item.value)}' : '$item';

/// One random run. It keeps every value it makes and picks its operands from
/// all of them, the latest most often.
final class Run {
  Run(this.seed, this.steps) : random = Random(seed);

  final int seed;
  final int steps;
  final Random random;
  int step = 0;

  final List<Pair<Seq, SeqModel>> seqs = [];
  final List<Pair<VSet, SetModel>> sets = [];
  final List<Pair<VMap, MapModel>> maps = [];
  final List<Walk> walks = [];

  /// Views and closures made from a value, with what they must still give.
  final List<(List<String> Function(), List<String>)> captured = [];

  /// The most elements a value may have, or repeated `s + s` explodes.
  static const maxLength = 40;

  void check(bool ok, String what) {
    if (!ok) fail('seed $seed, step $step: $what');
  }

  void same(Object? actual, Object? expected, String what) =>
      check(actual == expected, '$what gave $actual, not $expected');

  void sameTexts(
    Iterable<Object?> actual,
    List<String> expected,
    String what,
  ) => same(actual.map(_show).join(';'), expected.join(';'), what);

  void throws<E extends Object>(Object? Function() body, String what) {
    try {
      body();
    } on Object catch (error) {
      return check(error is E, '$what threw ${error.runtimeType}');
    }
    check(false, '$what did not throw');
  }

  P pick<P>(List<P> pool) => random.nextInt(3) > 0
      ? pool[pool.length - 1 - random.nextInt(min(2, pool.length))]
      : pool[random.nextInt(pool.length)];

  /// A small value: a number, a string, null, or a collection made before.
  (Object?, Model) element() {
    switch (random.nextInt(12)) {
      case 0:
        final p = pick(seqs);
        if (p.model.text.length < 60) return (p.value, p.model);
      case 1:
        final p = pick(sets);
        if (p.model.text.length < 60) return (p.value, p.model);
      case 2:
        final p = pick(maps);
        if (p.model.text.length < 60) return (p.value, p.model);
      case 3:
        return (null, Atom(null));
      case 4 || 5:
        final s = 'abcdefgh'[random.nextInt(8)];
        return (s, Atom(s));
    }
    final n = random.nextInt(24);
    return (n, Atom(n));
  }

  /// A value equal to that of [model], with its sets and maps in reverse.
  (Object?, Model) equalTo(Model model) {
    Model reverse(Model m) => switch (m) {
      Atom() => m,
      SeqModel(:final items) => SeqModel([...items.map(reverse)]),
      SetModel(:final items) => SetModel(items.reversed.map(reverse)),
      MapModel(:final items) => MapModel(
        items.reversed.map((e) => (reverse(e.$1), reverse(e.$2))),
      ),
    };
    final reversed = reverse(model);
    return (reversed.build(), reversed);
  }

  /// Something to add to a collection of [present]: now and then a value that
  /// equals one of them but iterates in another order.
  (Object?, Model) elementFor(Iterable<Model> present) =>
      present.isNotEmpty && random.nextInt(3) == 0
      ? equalTo(present.elementAt(random.nextInt(present.length)))
      : element();

  List<(Object?, Model)> elements() => [
    for (var n = random.nextInt(4); n > 0; n--) element(),
  ];

  void addSeq(Seq value, List<Model> items) {
    if (items.length > maxLength) return;
    final pair = (value: value, model: SeqModel(items));
    seqs.add(pair);
    checkSeq(pair);
  }

  void addSet(VSet value, Iterable<Model> items) {
    final pair = (value: value, model: SetModel(items));
    sets.add(pair);
    checkSet(pair);
  }

  void addMap(VMap value, Iterable<(Model, Model)> items) {
    final pair = (value: value, model: MapModel(items));
    maps.add(pair);
    checkMap(pair);
  }

  void checkSeq(Pair<Seq, SeqModel> p) {
    final (:value, :model) = p;
    final texts = [for (final m in model.items) m.text];
    same('$value', model.text, 'toString');
    same(value.length, texts.length, 'length');
    same(value.isEmpty, texts.isEmpty, 'isEmpty');
    same(value.isNotEmpty, texts.isNotEmpty, 'isNotEmpty');
    sameTexts(value, texts, 'iteration');
    for (var i = 0; i < texts.length; i++) {
      same('${value[i]}', texts[i], '[$i]');
    }
    if (texts.isEmpty) {
      throws<StateError>(() => value.first, 'first');
      throws<StateError>(() => value.last, 'last');
    } else {
      same('${value.first}', texts.first, 'first');
      same('${value.last}', texts.last, 'last');
      same('${value.elementAt(texts.length - 1)}', texts.last, 'elementAt');
    }
    throws<RangeError>(() => value[-1], '[-1]');
    throws<RangeError>(() => value[texts.length], '[length]');
  }

  void checkSet(Pair<VSet, SetModel> p) {
    final (:value, :model) = p;
    final texts = [for (final m in model.items) m.text];
    same('$value', model.text, 'toString');
    same(value.length, texts.length, 'length');
    same(value.isEmpty, texts.isEmpty, 'isEmpty');
    same(value.isNotEmpty, texts.isNotEmpty, 'isNotEmpty');
    sameTexts(value, texts, 'iteration');
    check(value.every(value.contains), 'a set lacks an element of its own');
  }

  void checkMap(Pair<VMap, MapModel> p) {
    final (:value, :model) = p;
    final keys = [for (final (k, _) in model.items) k.text];
    final values = [for (final (_, v) in model.items) v.text];
    same('$value', model.text, 'toString');
    same(value.length, keys.length, 'length');
    same(value.isEmpty, keys.isEmpty, 'isEmpty');
    same(value.isNotEmpty, keys.isNotEmpty, 'isNotEmpty');
    sameTexts(value.entries.map((e) => e.key), keys, 'entries');
    sameTexts(value.values, values, 'values');
    for (final (i, entry) in value.entries.indexed) {
      same('${value[entry.key]}', values[i], '[key]');
      same('${value.lookup(entry.key)}', values[i], 'lookup');
    }
    // Not on every map: a value keeps its keys once it was asked for them.
    if (random.nextInt(4) == 0) sameTexts(value.keys, keys, 'keys');
  }

  /// Compares with values built at once, and so checks `==` and `hashCode`.
  void checkEquality(Object value, Model model) {
    final fresh = model.build()!;
    check(value == fresh && fresh == value, '${model.text} is not itself');
    same(value.hashCode, fresh.hashCode, 'hashCode of ${model.text}');
  }

  void stepSeq() {
    final (value: s, model: m) = pick(seqs);
    final n = m.items.length;
    switch (random.nextInt(12)) {
      case 0:
        final more = elements();
        addSeq(Seq([for (final (v, _) in more) v]), [
          for (final e in more) e.$2,
        ]);
      case 1 || 2 || 3:
        final (v, e) = element();
        addSeq(s + Seq([v]), [...m.items, e]);
      case 4 || 5:
        final (v, e) = element();
        addSeq(Seq([v]) + s, [e, ...m.items]);
      case 6:
        final (value: t, model: o) = pick(seqs);
        addSeq(s + t, [...m.items, ...o.items]);
        same(s == t, m.canonical == o.canonical, '${m.text} == ${o.text}');
      case 7:
        final (from, to) = (
          random.nextInt(n + 3) - 1,
          random.nextInt(n + 3) - 1,
        );
        if (0 <= from && from <= to && to <= n) {
          addSeq(s.sublist(from, to), m.items.sublist(from, to));
        } else {
          throws<RangeError>(() => s.sublist(from, to), 'sublist($from, $to)');
        }
      case 8 when n > 0:
        addSeq(s.sublist(1), m.items.sublist(1));
      case 9 when n > 0:
        addSeq(s.sublist(0, n - 1), m.items.sublist(0, n - 1));
      case 10:
        final (v, e) = element();
        final has = m.items.any((i) => i.canonical == e.canonical);
        same(s.contains(v), has, '${m.text}.contains(${e.text})');
        final set = VSet(s);
        addSet(set, m.items);
      default:
        final texts = [for (final i in m.items) i.text];
        walks.add(Walk(s, texts));
        final lazy = s.map((e) => '$e');
        captured.add((lazy.toList, texts));
        s.toList().clear();
    }
  }

  void stepSet() {
    final (value: s, model: m) = pick(sets);
    switch (random.nextInt(9)) {
      case 0:
        final more = elements();
        addSet(VSet([for (final (v, _) in more) v]), more.map((e) => e.$2));
      case 1 || 2 || 3:
        final (v, e) = elementFor(m.items);
        if (random.nextInt(3) > 0) {
          addSet(s.union(VSet([v])), [...m.items, e]);
        } else {
          addSet(VSet([v]).union(s), [e, ...m.items]);
        }
      case 4:
        final (value: t, model: o) = pick(sets);
        addSet(s.union(t), [...m.items, ...o.items]);
      case 5:
        final (value: t, model: o) = pick(sets);
        addSet(s.intersection(t), m.items.where(o.has));
        addSet(s.difference(t), m.items.where((i) => !o.has(i)));
      case 6:
        final (value: t, model: o) = pick(sets);
        same(s.isSubsetOf(t), m.items.every(o.has), '${m.text} <= ${o.text}');
        same(s == t, m.canonical == o.canonical, '${m.text} == ${o.text}');
        addSeq(Seq(s), m.items);
      case 7:
        final (v, e) = element();
        same(s.contains(v), m.has(e), '${m.text}.contains(${e.text})');
      default:
        final texts = [for (final i in m.items) i.text];
        walks.add(Walk(s, texts));
        captured.add((() => [for (final e in s) '$e'], texts));
        s.toSet().clear();
    }
  }

  void stepMap() {
    final (value: s, model: m) = pick(maps);
    switch (random.nextInt(8)) {
      case 0:
        final keys = elements();
        final (v, e) = element();
        addMap(VMap({for (final (k, _) in keys) k: v}), [
          for (final (_, k) in keys) (k, e),
        ]);
      case 1 || 2 || 3:
        final (k, key) = elementFor(m.items.map((e) => e.$1));
        final (v, e) = element();
        addMap(s.withEntry(k, v), [...m.items, (key, e)]);
      case 4:
        final (k, key) = element();
        final at = m.find(key);
        same(s.containsKey(k), at >= 0, '${m.text} has ${key.text}');
        if (at >= 0) {
          same('${s[k]}', m.items[at].$2.text, '[${key.text}]');
        } else {
          same(s.lookup(k), null, 'lookup(${key.text})');
          throws<ArgumentError>(() => s[k], '[${key.text}]');
        }
      case 5:
        final (value: t, model: o) = pick(maps);
        same(s == t, m.canonical == o.canonical, '${m.text} == ${o.text}');
        final keys = s.keys;
        addSet(keys, m.items.map((e) => e.$1));
      case 6:
        addMap(VMap(s.toMap()), m.items);
        s.toMap().clear();
      default:
        final entries = [for (final (k, v) in m.items) '${k.text}: ${v.text}'];
        final values = [for (final (_, v) in m.items) v.text];
        walks
          ..add(Walk(s.entries, entries))
          ..add(Walk(s.values, values));
        final view = s.values;
        captured.add((() => [for (final v in view) '$v'], values));
    }
  }

  void advance(Walk walk) {
    final more = walk.iterator.moveNext();
    same(more, walk.next < walk.expected.length, 'moveNext');
    if (!more) return;
    same(_show(walk.iterator.current), walk.expected[walk.next], 'current');
    walk.next++;
  }

  /// Runs, and returns the number of values made.
  int call() {
    addSeq(Seq.empty(), []);
    addSet(VSet.empty(), []);
    addMap(VMap.empty(), []);
    for (step = 1; step <= steps; step++) {
      [stepSeq, stepSeq, stepSet, stepMap][random.nextInt(4)]();
      if (walks.isNotEmpty) advance(pick(walks));
      // Now and then early, so that some values keep a hash while others
      // grow from them.
      if (random.nextInt(4) == 0) {
        final p = pick(seqs);
        checkEquality(p.value, p.model);
      }
      if (random.nextInt(4) == 0) {
        final p = pick(sets);
        checkEquality(p.value, p.model);
      }
      if (random.nextInt(4) == 0) {
        final p = pick(maps);
        checkEquality(p.value, p.model);
      }
    }
    for (final p in seqs) {
      checkSeq(p);
      checkEquality(p.value, p.model);
    }
    for (final p in sets) {
      checkSet(p);
      checkEquality(p.value, p.model);
    }
    for (final p in maps) {
      checkMap(p);
      checkEquality(p.value, p.model);
    }
    for (final walk in walks) {
      while (walk.next < walk.expected.length) {
        advance(walk);
      }
      advance(walk);
    }
    for (final (view, expected) in captured) {
      sameTexts(view(), expected, 'a captured view');
    }
    return seqs.length + sets.length + maps.length;
  }
}

int _run(int seed) => Run(seed, seed % 50 == 0 ? 400 : 40)();

/// An element whose `==` and `hashCode` run [onHash] first.
final class Meddler {
  Meddler(this.id, this.onHash);
  final int id;
  final void Function() onHash;

  @override
  bool operator ==(Object other) => other is Meddler && other.id == id;

  @override
  int get hashCode {
    onHash();
    return id;
  }
}

/// Calls [body] with [depth] calls of this function on the stack.
int _atDepth(int depth, void Function() body) {
  if (depth > 0) return 1 + _atDepth(depth - 1, body);
  body();
  return 0;
}

/// Whether [body] ran to its end and not into a stack overflow.
bool _fits(void Function() body) {
  try {
    body();
    return true;
  } on StackOverflowError {
    return false;
  }
}

/// Expects a set and a map to hold just the [keys], and to grow from there.
void _expectIntact<K>(
  ValueSet<K> set,
  ValueMap<K, int> map,
  List<K> keys,
  K another,
  String reason,
) {
  expect([...set], keys, reason: reason);
  expect([...map.entries.map((e) => e.key)], keys, reason: reason);
  expect(keys.every(set.contains), isTrue, reason: reason);
  expect(keys.every(map.containsKey), isTrue, reason: reason);
  expect(set.contains(another), isFalse, reason: reason);
  expect(map.containsKey(another), isFalse, reason: reason);
  final fresh = ValueSet<K>(keys);
  expect(set == fresh && fresh == set, isTrue, reason: reason);
  expect(set.union(fresh), same(set), reason: reason);
  final more = set.union(ValueSet<K>([...keys, another]));
  expect([...more], [...keys, another], reason: reason);
  expect(more.every(more.contains), isTrue, reason: reason);
  expect(map.withEntry(keys.first, 5).length, keys.length, reason: reason);
  final longer = map.withEntry(another, 5);
  expect(longer.length, keys.length + 1, reason: reason);
  expect(longer[another], 5, reason: reason);
}

/// The value after [steps] steps from [start], when no step copies the whole.
///
/// [start] makes the first value for a loop of the given number of steps. A
/// loop that takes longer than [allowed] is compared with itself, at
/// [compareAt] steps, a twentieth of [steps] when not given, and at eight
/// times as many. The comment above the first loop test gives the reasons.
T _grownWithoutCopying<T>(
  T Function(int steps) start,
  T Function(T value, int i) step, {
  required int steps,
  int? compareAt,
  Duration allowed = const Duration(seconds: 5),
}) {
  var value = start(steps);
  final watch = Stopwatch()..start();
  for (var i = 1; i <= steps; i++) {
    value = step(value, i);
    final look = watch.isRunning && (i % 1000 == 0 || i == steps);
    if (look && watch.elapsed > allowed) {
      // Compared once. The loop then goes on with no limit.
      watch.stop();
      _expectNoCopying(
        start,
        step,
        compareAt ?? steps ~/ 20,
        '$i of $steps steps took ${watch.elapsed}',
      );
    }
  }
  return value;
}

/// What a failed comparison says of its short runs of [steps] steps.
///
/// [ran] of them went to their last step, in [mean] on average. [cut] is the
/// step reached and the time taken by one more that the limit cut off.
String _shortRuns(int steps, int ran, Duration mean, [(int, Duration)? cut]) =>
    [
      '$ran short runs of $steps steps',
      if (ran > 0) '$mean on average',
      if (cut case (final step, final time))
        'a last short run cut off at step $step of $steps after $time',
    ].join(', ');

/// Fails unless eight times [steps] take under 32 times as long as [steps].
///
/// The long run goes in eight parts, each directly after a short run, so
/// that a machine that slows down slows both.
///
/// The whole comparison may take [limit]. Only the tests of its message give
/// one of their own.
void _expectNoCopying<T>(
  T Function(int steps) start,
  T Function(T value, int i) step,
  int steps,
  String reason, {
  Duration limit = const Duration(seconds: 15),
}) {
  const least = Duration(milliseconds: 1);
  final whole = Stopwatch()..start();
  final tries = <String>[];

  // Takes a run from its step [from] to its step [to], timed by [watch], and
  // gives its value and the step reached. It ends early when the comparison
  // is out of time, or when [watch] is at [most].
  (T, int) run(T value, int from, int to, Stopwatch watch, [Duration? most]) {
    var i = from;
    watch.start();
    while (i < to) {
      value = step(value, ++i);
      if (i % 100 != 0 && i != to) continue;
      if (whole.elapsed >= limit) break;
      if (most != null && watch.elapsed >= most) break;
    }
    watch.stop();
    return (value, i);
  }

  Never stop(String why) => fail(
    '$reason, and it could not be shown not to copy: $why '
    '(${tries.join('; ')})',
  );

  for (var n = 1; n <= 3; n++) {
    final short = Stopwatch();
    final long = Stopwatch();
    var value = start(steps * 8);
    var reached = 0;
    var part = 0;
    var mean = least;
    (int, Duration)? cut;
    bool over() => whole.elapsed >= limit || long.elapsed >= mean * 32;
    do {
      part++;
      final before = short.elapsed;
      final (_, shortReached) = run(start(steps), 0, steps, short);
      if (shortReached == steps) {
        mean = short.elapsed ~/ part;
        if (mean < least) mean = least;
      } else {
        // Only the limit ends a short run early, so this one is the last, and
        // the mean stays that of the whole runs.
        cut = (shortReached, short.elapsed - before);
      }
      (value, reached) = run(value, reached, steps * part, long, mean * 32);
    } while (part < 8 && !over());
    if (!over()) return;
    final ran = cut == null ? part : part - 1;
    tries.add(
      'try $n: ${_shortRuns(steps, ran, mean, cut)}, and '
      '$reached of ${steps * 8} steps of the long run in ${long.elapsed}',
    );
    if (whole.elapsed >= limit) {
      stop('the comparison used up its ${limit.inSeconds} seconds');
    }
  }
  stop('each long run took 32 times the mean of its short runs');
}

void main() {
  test('no value ever changes, whatever is built from it', () {
    var values = 0;
    for (var seed = 1; seed <= 3000; seed++) {
      values += _run(seed);
    }
    // Guards the test itself: the runs must have made something.
    expect(values, greaterThan(60000));
  });

  test('two continuations of one value do not meet', () {
    final seq = ValueSeq<int>([1]) + ValueSeq<int>([2]);
    final after = [
      for (var i = 3; i < 6; i++) seq + ValueSeq<int>([i]),
    ];
    final before = [
      for (var i = 3; i < 6; i++) ValueSeq<int>([i]) + seq,
    ];
    expect('$after', '[[1, 2, 3], [1, 2, 4], [1, 2, 5]]');
    expect('$before', '[[3, 1, 2], [4, 1, 2], [5, 1, 2]]');
    expect('$seq', '[1, 2]');

    final set = ValueSet<int>([1]).union(ValueSet<int>([2]));
    final sets = [
      for (var i = 3; i < 6; i++) set.union(ValueSet<int>([i])),
    ];
    expect('$sets', '[{1, 2, 3}, {1, 2, 4}, {1, 2, 5}]');
    expect(set.contains(3), isFalse);
    final front = ValueSet<int>([7]).union(sets.first);
    expect('$front ${sets.first}', '{7, 1, 2, 3} {1, 2, 3}');
    // 7 is in the shared storage now, in front of this set.
    expect('${sets.first.union(ValueSet<int>([7]))}', '{1, 2, 3, 7}');
    expect('${front.union(ValueSet<int>([8]))}', '{7, 1, 2, 3, 8}');
    expect('${ValueSet<int>([8]).union(sets.first)}', '{8, 1, 2, 3}');
    expect('${ValueSet<int>([2]).union(front)}', '{2, 7, 1, 3}');
    expect('${set.union(ValueSet<int>([4, 3]))}', '{1, 2, 4, 3}');

    final map = ValueMap<int, int>.empty().withEntry(1, 1);
    final maps = [for (var i = 3; i < 6; i++) map.withEntry(2, i)];
    expect('$maps', '[{1: 1, 2: 3}, {1: 1, 2: 4}, {1: 1, 2: 5}]');
    expect(map.lookup(2), isNull);
    final replaced = map.withEntry(1, 9);
    expect('${map.withEntry(6, 6)}', '{1: 1, 6: 6}');
    expect('${replaced.withEntry(7, 7)}', '{1: 9, 7: 7}');
    expect('$replaced $map', '{1: 9} {1: 1}');
    expect(() => map[2], throwsArgumentError);
  });

  test('appending to the const empty sequence leaves it empty', () {
    const steps = 1000;
    const empty = ValueSeq<int>.empty();
    final results = [
      for (var i = 0; i < steps; i++) empty + ValueSeq<int>([i]),
    ];
    final longer = [
      for (final (i, result) in results.indexed)
        result + ValueSeq<int>([i + steps]),
    ];
    expect(empty.length, 0);
    expect(empty.toList(), isEmpty);
    expect(empty, ValueSeq<int>([]));
    for (var i = 0; i < steps; i++) {
      expect(results[i].toList(), [i]);
      expect(longer[i].toList(), [i, i + steps]);
    }
  });

  test('a sequence can be added to itself and to its slices', () {
    final s = ValueSeq<int>([1, 2, 3]);
    final twice = s + s;
    final around = s.sublist(2) + twice + twice.sublist(0, 1);
    expect(twice.toList(), [1, 2, 3, 1, 2, 3]);
    expect(around.toList(), [3, 1, 2, 3, 1, 2, 3, 1]);
    expect((around.sublist(1) + around).toList(), [
      ...[1, 2, 3, 1, 2, 3, 1],
      ...[3, 1, 2, 3, 1, 2, 3, 1],
    ]);
    expect(s.toList(), [1, 2, 3]);
  });

  test('a wider value is not put in the storage of a narrower one', () {
    final ints = ValueSeq<int>([2, 3]);
    final nums = ValueSeq<num>([1.5]) + ints;
    expect((ValueSeq<num>([0.5]) + nums).toList(), [0.5, 1.5, 2, 3]);
    expect(ints.toList(), [2, 3]);

    final intSet = ValueSet<int>([2, 3]);
    final numSet = ValueSet<num>([1.5]).union(intSet);
    expect(numSet.union(ValueSet<num>([0.5])).toList(), [1.5, 2, 3, 0.5]);
    expect(intSet.toList(), [2, 3]);
  });

  test('a long queue keeps its order', () {
    var queue = ValueSeq<int>([0, 1, 2]);
    for (var i = 3; i < 1000; i++) {
      queue = queue.sublist(1) + ValueSeq<int>([i]);
      expect(queue.toList(), [i - 2, i - 1, i]);
    }
  });

  test('elements that build from the same collection do no harm', () {
    // Growing a collection calls hashCode, which grows that collection.
    for (var trigger = 1; trigger < 16; trigger++) {
      for (final fails in [false, true]) {
        var calls = 0;
        var set = ValueSet<Object>([1, 2]);
        var map = ValueMap<Object, int>({1: 1, 2: 2});
        final (baseSet, baseMap) = (set, map);
        final frontSet = ValueSet<Object>([1, 2]);
        final inner = <Object>[];
        final item = Meddler(7, () {
          if (++calls % trigger != 0) return;
          inner
            ..add(baseSet.union(ValueSet<Object>(['x'])))
            ..add(ValueSet<Object>(['y']).union(frontSet))
            ..add(baseMap.withEntry('x', 9));
          if (fails) throw StateError('no hash');
        });
        for (var round = 0; round < 3; round++) {
          try {
            set = baseSet.union(ValueSet<Object>([item]));
            expect(set.length, 3);
            expect(set.last, same(item));
            set = ValueSet<Object>([item]).union(frontSet);
            expect(set.length, 3);
            expect(set.first, same(item));
          } on StateError {
            expect(fails, isTrue);
          }
          try {
            map = baseMap.withEntry(item, 3);
            expect(map.values.toList(), [1, 2, 3]);
          } on StateError {
            expect(fails, isTrue);
          }
        }
        expect('$baseSet $frontSet $baseMap', '{1, 2} {1, 2} {1: 1, 2: 2}');
        expect('${baseSet.union(ValueSet<Object>([3]))}', '{1, 2, 3}');
        expect('${baseMap.withEntry(3, 3)}', '{1: 1, 2: 2, 3: 3}');
        for (final value in inner) {
          expect(
            '$value',
            anyOf('{1, 2, x}', '{y, 1, 2}', '{1: 1, 2: 2, x: 9}'),
          );
        }
      }
    }
  });

  test('a hashCode that throws while a set or map is built does no harm', () {
    // A hash table that is full hashes its keys again when it grows, at a size
    // that depends on the platform. So every size is tried, and an old key and
    // the new one each fail at every call that the addition makes.
    for (var size = 1; size < 70; size++) {
      for (final victim in [0, size - 1, 1000]) {
        for (var failing = 1; failing <= 4; failing++) {
          for (final inFront in [false, true]) {
            var armed = false;
            var calls = 0;
            Meddler item(int id) => Meddler(id, () {
              if (armed && id == victim && ++calls == failing) {
                throw StateError('no hash');
              }
            });
            final keys = [for (var i = 0; i < size; i++) item(i)];
            final set = ValueSet<Meddler>(keys);
            final map = ValueMap<Meddler, int>({for (final k in keys) k: k.id});
            final added = item(1000);
            final single = ValueSet<Meddler>([added]);
            void attempt(void Function() body) {
              calls = 0;
              armed = true;
              try {
                body();
              } on StateError {
                // What it was building is lost, and nothing else may be.
              }
              armed = false;
            }

            // The lookup in the result is what hashes the new key.
            ValueSet<Meddler>? grown;
            attempt(() {
              grown = inFront ? single.union(set) : set.union(single);
              grown!.contains(added);
            });
            ValueMap<Meddler, int>? longer;
            attempt(() {
              longer = map.withEntry(added, 1);
              longer!.containsKey(added);
            });
            final reason = 'size $size, victim $victim, call $failing';
            if (grown case final ValueSet<Meddler> g) {
              expect(g.length, size + 1, reason: reason);
              expect(g.every(g.contains), isTrue, reason: reason);
            }
            if (longer case final ValueMap<Meddler, int> l) {
              expect(l.keys.every(l.containsKey), isTrue, reason: reason);
              expect(l[added], 1, reason: reason);
            }
            _expectIntact(set, map, keys, item(1001), reason);
          }
        }
      }
    }
  });

  test('a lookup from inside a hashCode finds every key', () {
    for (var size = 1; size < 70; size++) {
      void Function()? hook;
      var lookups = 0;
      Meddler item(int id) => Meddler(id, () {
        final body = hook;
        hook = null; // The lookup hashes too.
        body?.call();
        hook = body;
      });
      final keys = [for (var i = 0; i < size; i++) item(i)];
      final set = ValueSet<Meddler>(keys);
      final map = ValueMap<Meddler, int>({for (final k in keys) k: k.id});
      final added = item(1000);
      final single = ValueSet<Meddler>([added]);
      hook = () {
        lookups++;
        expect(keys.every(set.contains), isTrue, reason: 'size $size');
        expect(keys.every(map.containsKey), isTrue, reason: 'size $size');
      };
      final grown = set.union(single);
      expect(grown.contains(added), isTrue);
      final longer = map.withEntry(added, 1);
      expect(longer[added], 1);
      hook = null;
      expect(lookups, greaterThan(3));
      expect(grown.every(grown.contains), isTrue, reason: 'size $size');
      _expectIntact(set, map, keys, item(1001), 'size $size');
    }
  });

  // The cost the README states: a loop that grows a value, or takes it apart,
  // does not copy the whole at each step. Each of these five loops has five
  // seconds, far more than it needs on a machine with nothing else to do.
  //
  // There are two checks, because neither will do alone. The time alone fails
  // a correct loop on a busy machine. The ratio alone fails a fast loop, which
  // one pause of the scheduler can outlast. So a loop over its time is compared
  // with itself: eight times the steps take about eight times as long without
  // copying, and about sixty-four times with it. It fails at 32 times.
  //
  // Short runs and parts of the long run take turns, because a machine that
  // slows down after the short runs would make a correct loop look like one
  // that copies.
  //
  // The comparison has a limit of its own, 15 seconds, because a mutant that
  // times out fails the mutation test: a loop that copies must fail before
  // that.
  //
  // Measured on 2026-12-25 on one core, as the time of a long run over the mean
  // of its short runs. First on a quiet machine, where nothing else used the
  // core or its hyperthread for more than 3% of the time, and then with three
  // busy processes per core:
  //
  //   steps               loop                  quiet          busy
  //   10,000 and 80,000   append and prepend    6.2 to 10.6    6.3 to 9.3
  //                       append to a string    2.9 to 13.4    3.4 to 63.6
  //                       take a string apart   2.0 to 10.5    0.8 to 22.2
  //   5,000 and 40,000    add to a map          5.4 to 17.6    10.3 to 18.9
  //                       add to a set          4.8 to 13.6    8.4 to 14.7
  //
  // The 63.6 is one long run of a loop whose short run takes 1 to 2 ms. The
  // next long run of the same loop took 12.1 times, and one is enough to pass.
  //
  // With a list that is copied at each step, every long run was stopped at 32
  // times, after this many of its steps:
  //
  //   80,000 steps: 30,300 to 33,700 quiet, 29,300 to 30,100 busy
  //   40,000 steps: 19,500 to 20,400 quiet, 19,500 to 21,100 busy
  //
  // Bound to no core, beside the whole suite, the map and the set took 6.4 to
  // 23.9 times at 5,000 and 40,000 steps.
  test('a loop that appends, or prepends, does not copy each time', () {
    const steps = 200000;
    final (:appended, :prepended) = _grownWithoutCopying(
      (_) => (appended: ValueSeq<int>([0]), prepended: ValueSeq<int>([0])),
      (value, i) => (
        appended: value.appended + ValueSeq<int>([i]),
        prepended: ValueSeq<int>([i]) + value.prepended,
      ),
      steps: steps,
    );
    expect(appended.length, steps + 1);
    expect(appended.last, steps);
    expect(prepended.first, steps);
    expect(prepended.last, 0);
  });

  test('a loop that appends to a string does not copy each time', () {
    const steps = 200000;
    final text = _grownWithoutCopying(
      (_) => ValueString.empty(),
      (text, i) => text + ValueString('x'),
      steps: steps,
    );
    expect(text.length, steps);
    expect(text[0], 0x78);
    expect(text[steps - 1], 0x78);
  });

  test('a loop that takes a string apart does not copy each time', () {
    const steps = 200000;
    final rest = _grownWithoutCopying(
      (steps) => ValueString('x' * steps + 'y'),
      (rest, i) => rest.sublist(1),
      steps: steps,
    );
    expect(rest, ValueString('y'));
  });

  test('a loop that adds entries to a map does not copy each time', () {
    const steps = 100000;
    final map = _grownWithoutCopying(
      (_) => ValueMap<int, int>.empty(),
      (map, i) => map.withEntry(i, i),
      steps: steps,
    );
    expect(map.length, steps);
    expect(map.keys.first, 1);
    expect(map.keys.last, steps);
    expect(map[steps ~/ 2], steps ~/ 2);
    expect(map.lookup(steps + 1), isNull);
  });

  test('a loop that adds elements to a set does not copy each time', () {
    const steps = 100000;
    final set = _grownWithoutCopying(
      (_) => ValueSet<int>.empty(),
      (set, i) => set.union(ValueSet<int>([i])),
      steps: steps,
    );
    expect(set.length, steps);
    expect(set.first, 1);
    expect(set.last, steps);
    expect(set.contains(steps ~/ 2), isTrue);
    expect(set.contains(steps + 1), isFalse);
  });

  test('the check for copying fails a loop that copies each time', () {
    expect(
      () => _grownWithoutCopying(
        (_) => <int>[],
        (list, i) => [...list, i],
        steps: 40000,
        compareAt: 4000,
        allowed: Duration.zero,
      ),
      throwsA(
        isA<TestFailure>().having(
          (f) => f.message,
          'message',
          contains('short runs'),
        ),
      ),
    );
  });

  test('the check for copying passes a slow loop that does not copy', () {
    const steps = 100000;
    final map = _grownWithoutCopying(
      (_) => ValueMap<int, int>.empty(),
      (map, i) => map.withEntry(i, i),
      steps: steps,
      compareAt: 10000,
      allowed: Duration.zero,
    );
    expect(map.length, steps);
    expect(map.keys.first, 1);
    expect(map.keys.last, steps);
    expect(map[steps ~/ 2], steps ~/ 2);
  });

  // With no time at all, a run is cut off at its first look at the clock,
  // which is at step 100.
  test('the comparison names a short run that its limit cut off', () {
    expect(
      () => _expectNoCopying(
        (_) => 0,
        (value, i) => value + 1,
        1000,
        'slow',
        limit: Duration.zero,
      ),
      throwsA(
        isA<TestFailure>().having(
          (f) => f.message,
          'message',
          allOf(
            contains('the comparison used up its 0 seconds'),
            contains(
              'try 1: 0 short runs of 1000 steps, '
              'a last short run cut off at step 100 of 1000 after ',
            ),
            isNot(contains('on average')),
          ),
        ),
      ),
    );
  });

  test(
    'the comparison reports a short run that ended at its limit as whole',
    () {
      expect(
        () => _expectNoCopying(
          (_) => 0,
          (value, i) => value + 1,
          100,
          'slow',
          limit: Duration.zero,
        ),
        throwsA(
          isA<TestFailure>().having(
            (f) => f.message,
            'message',
            allOf(
              contains('the comparison used up its 0 seconds'),
              contains('try 1: 1 short runs of 100 steps, '),
              contains(' on average, and 100 of 800 steps of the long run in '),
              isNot(contains('cut off')),
            ),
          ),
        ),
      );
    },
  );

  test('the average is of whole short runs only', () {
    const mean = Duration(seconds: 3);
    expect(
      _shortRuns(5000, 2, mean),
      '2 short runs of 5000 steps, 0:00:03.000000 on average',
    );
    expect(
      _shortRuns(5000, 2, mean, (1200, const Duration(seconds: 9))),
      '2 short runs of 5000 steps, 0:00:03.000000 on average, '
      'a last short run cut off at step 1200 of 5000 after 0:00:09.000000',
    );
  });

  test(
    'a stack overflow while a collection grows does no harm',
    () {
      final keys = [for (var i = 1; i <= 8; i++) i];
      final single = ValueSet<int>([99]);
      void grow(ValueSet<int> set, int depth) =>
          _atDepth(depth, () => set.union(single).contains(99));
      var fits = 0;
      var overflows = 1 << 22;
      while (overflows - fits > 1) {
        final middle = (fits + overflows) ~/ 2;
        if (_fits(() => grow(ValueSet<int>(keys), middle))) {
          fits = middle;
        } else {
          overflows = middle;
        }
      }
      var cut = 0;
      for (var depth = fits - 200; depth < fits + 200; depth++) {
        final set = ValueSet<int>(keys);
        final other = ValueSet<int>(keys);
        final map = ValueMap<int, int>({for (final k in keys) k: k});
        final seq = ValueSeq<int>(keys);
        if (!_fits(() => grow(set, depth))) cut++;
        _fits(() => _atDepth(depth, () => single.union(other).contains(99)));
        _fits(() => _atDepth(depth, () => map.withEntry(99, 1)[99]));
        _fits(() => _atDepth(depth, () => seq + ValueSeq<int>([99])));
        _expectIntact(set, map, keys, 50, 'depth $depth');
        _expectIntact(other, map, keys, 50, 'depth $depth');
        expect(seq.toList(), keys, reason: 'depth $depth');
        expect((seq + ValueSeq<int>([9])).toList(), [...keys, 9]);
      }
      // Guards the test itself: some of the additions must have been cut short.
      // Not as JavaScript, where the depth that fits changes from call to call
      // as the engine optimises, so the window may miss every overflow.
      const asJavaScript = identical(0, 0.0);
      if (!asJavaScript) expect(cut, greaterThan(0));
    },
    // There an overflow is an error of the host, which Dart cannot catch.
    skip: const bool.fromEnvironment('dart.tool.dart2wasm')
        ? 'no StackOverflowError on WebAssembly'
        : false,
  );
}
