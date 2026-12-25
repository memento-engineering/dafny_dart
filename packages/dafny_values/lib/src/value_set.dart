import 'hash_trie.dart';
import 'memo.dart';
import 'value_seq.dart';

/// An immutable finite set that compares by content: Dafny's `set<T>`.
///
/// Two sets are equal when each contains every element of the other,
/// whatever their type arguments and whatever order they were built in.
/// [hashCode] agrees with `==`, so a set can be a member of another set and
/// a key of a `ValueMap`.
///
/// The elements must themselves be values: immutable, with `==` and
/// `hashCode` that follow their contents.
///
/// Iteration follows insertion order: the order of the elements a set was
/// created from, without repeats. It never depends on hash codes, so a
/// program iterates a set in the same order on every run and every platform.
/// Two equal sets may still iterate in different orders, and so print
/// differently, when they were built in different orders.
final class ValueSet<T> extends Iterable<T> {
  /// Creates a set holding the distinct [elements].
  ///
  /// The elements are copied. Of several equal elements the first is kept. A
  /// `ValueSet<T>` cannot change and is returned as it is.
  factory ValueSet(Iterable<T> elements) {
    // Not `is` alone: a ValueSet<int> is a ValueSet<num>, but its [union]
    // rejects a ValueSet<num>, so only a set of exactly T can stand in for one.
    if (elements is ValueSet<T> && elements.runtimeType == ValueSet<T>) {
      return elements;
    }
    return ValueSet._distinct(Set<T>.of(elements));
  }

  /// Creates the set with no elements, which can be a Dart constant.
  ///
  /// Nothing is ever added to its storage. It keeps no [hashCode] either,
  /// because computing that takes constant time here.
  const ValueSet.empty()
    : _items = const ValueSeq<Never>.empty(),
      _index = const HashTrie.empty(),
      _hash = null;

  /// Creates a set of [elements], no two of which are equal.
  ValueSet._distinct(Iterable<T> elements)
    : this._(ValueSeq<T>(elements), HashTrie.of(elements));

  ValueSet._(this._items, this._index) : _hash = Memo<int>();

  /// The elements, in insertion order.
  ///
  /// A `ValueSeq<Never>` in a value of [ValueSet.empty], because a constant
  /// cannot name [T]. So nothing is added to it, and it is not handed out,
  /// when the set is empty.
  final ValueSeq<T> _items;

  /// Leads from the hash of an element to its position in [_items].
  final HashTrie _index;

  /// The hash, once it was asked for. No other value has this cell, and a
  /// value of [ValueSet.empty] has none.
  final Memo<int>? _hash;

  /// The number of elements. Constant time.
  @override
  int get length => _items.length;

  @override
  bool get isEmpty => _items.isEmpty;

  @override
  bool get isNotEmpty => _items.isNotEmpty;

  @override
  Iterator<T> get iterator => (isEmpty ? ValueSeq<T>.empty() : _items).iterator;

  /// Whether [element] is a member: Dafny's `element in s`.
  ///
  /// It follows one short path through an index, whatever the length.
  @override
  bool contains(Object? element) =>
      _index.find(_items, element, HashTrie.hashOf(element)) >= 0;

  /// The members of this set or of [other]: Dafny's `s + t`.
  ///
  /// The result iterates this set's elements first, then those only in
  /// [other].
  ///
  /// It costs one short path through an index for each element of [other], and
  /// does not copy this set: a loop that adds to its own last result takes the
  /// same small time for each element. The exception is a second union from the
  /// same set, which copies the order of its elements once.
  ValueSet<T> union(ValueSet<T> other) {
    if (other.isEmpty) return this;
    if (isEmpty) return ValueSet<T>(other);
    var result = this;
    for (final element in other._items) {
      result = result._adding(element);
    }
    return result;
  }

  /// This set with [element], or this set itself when it has an equal one.
  ///
  /// Only for a set that has an element: the storage of an empty one may take
  /// none.
  ///
  /// The code of the elements runs first. Then each part is made from finished
  /// ones and the set last, so an addition that is cut short leaves no trace.
  ValueSet<T> _adding(T element) {
    final hash = HashTrie.hashOf(element);
    if (_index.find(_items, element, hash) >= 0) return this;
    final items = _items + ValueSeq<T>([element]);
    final index = _index.adding(hash, length);
    return ValueSet._(items, index);
  }

  /// The members of this set that are also in [other]: Dafny's `s * t`.
  ///
  /// The result keeps this set's iteration order. The cost is linear in the
  /// length of this set.
  ValueSet<T> intersection(ValueSet<Object?> other) =>
      _keeping((item) => other.contains(item));

  /// The members of this set that are not in [other]: Dafny's `s - t`.
  ///
  /// The result keeps this set's iteration order. The cost is linear in the
  /// length of this set.
  ValueSet<T> difference(ValueSet<Object?> other) =>
      _keeping((item) => !other.contains(item));

  /// The elements that pass [test], or this set itself when all do.
  ValueSet<T> _keeping(bool Function(T item) test) {
    final kept = [
      for (final item in _items)
        if (test(item)) item,
    ];
    return kept.length == length ? this : ValueSet._distinct(kept);
  }

  /// Whether every member of this set is in [other]: Dafny's `s <= t`.
  bool isSubsetOf(ValueSet<Object?> other) =>
      length <= other.length && _items.every(other.contains);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ValueSet<Object?> &&
        other.length == length &&
        _items.every(other.contains);
  }

  /// A hash of the elements that ignores their order. It is computed once
  /// and kept.
  @override
  int get hashCode {
    final hash = _hash;
    if (hash == null) return Object.hashAllUnordered(_items);
    return hash.value ??= Object.hashAllUnordered(_items);
  }

  /// The elements in iteration order, as `{a, b, c}`.
  @override
  String toString() => '{${join(', ')}}';
}
