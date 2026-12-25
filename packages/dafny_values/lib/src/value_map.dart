import 'hash_trie.dart';
import 'memo.dart';
import 'value_seq.dart';
import 'value_set.dart';

/// An immutable finite map that compares by content: Dafny's `map<K, V>`.
///
/// Two maps are equal when they have the same keys and equal values under
/// each key, whatever their type arguments and whatever order they were
/// built in. [hashCode] agrees with `==`, so a map can be a member of a
/// `ValueSet` and a key of another map.
///
/// The keys and values must themselves be values: immutable, with `==` and
/// `hashCode` that follow their contents.
///
/// Iteration follows insertion order: the order in which the keys first
/// appeared. It never depends on hash codes, so a program iterates a map in
/// the same order on every run and every platform.
final class ValueMap<K, V> {
  /// Creates a map holding the [entries].
  ///
  /// The entries are copied, so a later change to [entries] does not show in
  /// the map.
  factory ValueMap(Map<K, V> entries) {
    // The source may tell keys apart by something other than `==`.
    final copy = Map<K, V>.of(entries);
    return ValueMap._(
      ValueSeq<K>(copy.keys),
      ValueSeq<V>(copy.values),
      HashTrie.of(copy.keys),
    );
  }

  /// Creates the map with no entries, which can be a Dart constant.
  ///
  /// Nothing is ever added to its storage. It keeps no [hashCode] and no [keys]
  /// either, because computing them takes constant time here.
  const ValueMap.empty()
    : _keys = const ValueSeq<Never>.empty(),
      _values = const ValueSeq<Never>.empty(),
      _index = const HashTrie.empty(),
      _hash = null,
      _keySet = null;

  ValueMap._(this._keys, this._values, this._index)
    : _hash = Memo<int>(),
      _keySet = Memo<ValueSet<K>>();

  /// The keys, in insertion order.
  ///
  /// They and [_values] are a `ValueSeq<Never>` in a value of
  /// [ValueMap.empty], because a constant cannot name [K] or [V]. So nothing is
  /// added to them, and they are not handed out, when the map is empty.
  final ValueSeq<K> _keys;

  /// The values, each at the position of its key in [_keys].
  final ValueSeq<V> _values;

  /// Leads from the hash of a key to its position in [_keys].
  final HashTrie _index;

  /// The hash, once it was asked for. No other value has this cell, and a
  /// value of [ValueMap.empty] has none.
  final Memo<int>? _hash;

  /// The set of the keys, once it was asked for. No other value has this cell,
  /// and a value of [ValueMap.empty] has none.
  final Memo<ValueSet<K>>? _keySet;

  /// The position of [key], or -1 when it has no value.
  int _find(Object? key) => _index.find(_keys, key, HashTrie.hashOf(key));

  /// The number of entries: Dafny's `|m|`. Constant time.
  int get length => _keys.length;

  /// Whether the map has no entries.
  bool get isEmpty => _keys.isEmpty;

  /// Whether the map has an entry.
  bool get isNotEmpty => _keys.isNotEmpty;

  /// Whether [key] has a value: Dafny's `key in m`.
  ///
  /// This and every other lookup follow one short path through an index,
  /// whatever the length.
  bool containsKey(Object? key) => _find(key) >= 0;

  /// The value under [key], which must be present: Dafny's `m[key]`.
  ///
  /// Unlike [Map.operator []], this never answers null for a missing key.
  /// Throws an [ArgumentError] when [key] has no value; use [lookup] when the
  /// key may be absent.
  V operator [](Object? key) {
    final position = _find(key);
    if (position < 0) {
      throw ArgumentError.value(key, 'key', 'No value under this key');
    }
    return _values[position];
  }

  /// The value under [key], or null when [key] has none.
  V? lookup(Object? key) {
    final position = _find(key);
    return position < 0 ? null : _values[position];
  }

  /// This map with [value] under [key]: Dafny's `m[key := value]`.
  ///
  /// A value already under [key] is replaced and the key keeps its place in
  /// the iteration order; a new key goes last. The result is a new map.
  ///
  /// A new key costs one short path through an index and does not copy this
  /// map: a loop that adds to its own last result takes the same small time for
  /// each entry. The exception is a second new key for the same map, which
  /// copies the order of its entries once. Replacing a value copies the values,
  /// so its cost is linear in the length.
  ValueMap<K, V> withEntry(K key, V value) {
    // The code of the keys runs first. Then each part is made from finished
    // ones and the map last, so an addition that is cut short leaves no trace.
    final hash = HashTrie.hashOf(key);
    if (isEmpty) {
      // New storage: that of an empty map may take no entry.
      return ValueMap._(
        ValueSeq<K>([key]),
        ValueSeq<V>([value]),
        const HashTrie.empty().adding(hash, 0),
      );
    }
    final position = _index.find(_keys, key, hash);
    if (position >= 0) {
      final values = ValueSeq<V>([
        for (var i = 0; i < length; i++) i == position ? value : _values[i],
      ]);
      return ValueMap._(_keys, values, _index);
    }
    final keys = _keys + ValueSeq<K>([key]);
    final values = _values + ValueSeq<V>([value]);
    final index = _index.adding(hash, length);
    return ValueMap._(keys, values, index);
  }

  /// The keys: Dafny's `m.Keys`. Computed once, in time linear in the length,
  /// and kept.
  ValueSet<K> get keys {
    final keySet = _keySet;
    if (keySet == null) return ValueSet<K>.empty();
    return keySet.value ??= ValueSet<K>(_keys);
  }

  /// The values, in the iteration order of their keys.
  Iterable<V> get values =>
      // Not the sequence itself, which prints and compares in its own way.
      _values.map((value) => value);

  /// The entries, in iteration order.
  Iterable<MapEntry<K, V>> get entries =>
      Iterable.generate(length, (i) => MapEntry(_keys[i], _values[i]));

  /// A new, growable [Map] with the entries of this map.
  Map<K, V> toMap() => Map<K, V>.fromEntries(entries);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ValueMap<Object?, Object?> || other.length != length) {
      return false;
    }
    for (var i = 0; i < length; i++) {
      final position = other._find(_keys[i]);
      if (position < 0 || other._values[position] != _values[i]) return false;
    }
    return true;
  }

  /// A hash of the entries that ignores their order. It is computed once and
  /// kept.
  @override
  int get hashCode {
    final hash = _hash;
    if (hash == null) return _hashOfEntries;
    return hash.value ??= _hashOfEntries;
  }

  int get _hashOfEntries => Object.hashAllUnordered(
    entries.map((entry) => Object.hash(entry.key, entry.value)),
  );

  /// The entries in iteration order, as `{k: v, l: w}`.
  @override
  String toString() {
    final parts = entries.map((e) => '${e.key}: ${e.value}');
    return '{${parts.join(', ')}}';
  }
}
