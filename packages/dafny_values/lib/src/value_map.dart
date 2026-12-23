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
  factory ValueMap(Map<K, V> entries) => ValueMap._(Map<K, V>.of(entries));

  /// Creates the map with no entries.
  ValueMap.empty() : this._(<K, V>{});

  ValueMap._(this._entries);

  /// The entries, in a map that keeps insertion order and is never changed.
  final Map<K, V> _entries;

  /// The number of entries: Dafny's `|m|`. Constant time.
  int get length => _entries.length;

  /// Whether the map has no entries.
  bool get isEmpty => _entries.isEmpty;

  /// Whether the map has an entry.
  bool get isNotEmpty => _entries.isNotEmpty;

  /// Whether [key] has a value: Dafny's `key in m`.
  bool containsKey(Object? key) => _entries.containsKey(key);

  /// The value under [key], which must be present: Dafny's `m[key]`.
  ///
  /// Unlike [Map.operator []], this never answers null for a missing key.
  /// Throws an [ArgumentError] when [key] has no value; use [lookup] when the
  /// key may be absent.
  V operator [](Object? key) {
    final value = _entries[key];
    if (value == null && !_entries.containsKey(key)) {
      throw ArgumentError.value(key, 'key', 'No value under this key');
    }
    return value as V;
  }

  /// The value under [key], or null when [key] has none.
  V? lookup(Object? key) => _entries[key];

  /// This map with [value] under [key]: Dafny's `m[key := value]`.
  ///
  /// A value already under [key] is replaced and the key keeps its place in
  /// the iteration order; a new key goes last. The result is a new map; its
  /// cost is linear in its length.
  ValueMap<K, V> withEntry(K key, V value) =>
      ValueMap._(Map<K, V>.of(_entries)..[key] = value);

  /// The keys: Dafny's `m.Keys`. Computed once and kept.
  late final ValueSet<K> keys = ValueSet<K>(_entries.keys);

  /// The values, in the iteration order of their keys.
  Iterable<V> get values => _entries.values;

  /// The entries, in iteration order.
  Iterable<MapEntry<K, V>> get entries => _entries.entries;

  /// A new, growable [Map] with the entries of this map.
  Map<K, V> toMap() => Map<K, V>.of(_entries);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ValueMap<Object?, Object?> || other.length != length) {
      return false;
    }
    for (final entry in _entries.entries) {
      final theirs = other._entries[entry.key];
      if (theirs == null && !other._entries.containsKey(entry.key)) {
        return false;
      }
      if (theirs != entry.value) return false;
    }
    return true;
  }

  /// A hash of the entries that ignores their order. It is computed once and
  /// kept.
  @override
  late final int hashCode = Object.hashAllUnordered(
    _entries.entries.map((entry) => Object.hash(entry.key, entry.value)),
  );

  /// The entries in iteration order, as `{k: v, l: w}`.
  @override
  String toString() {
    final parts = _entries.entries.map((e) => '${e.key}: ${e.value}');
    return '{${parts.join(', ')}}';
  }
}
