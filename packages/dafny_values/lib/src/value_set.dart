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
    return ValueSet._(Set<T>.of(elements));
  }

  /// Creates the set with no elements.
  ValueSet.empty() : this._(<T>{});

  ValueSet._(this._items);

  /// The elements, in a set that keeps insertion order and is never changed.
  final Set<T> _items;

  /// The number of elements. Constant time.
  @override
  int get length => _items.length;

  @override
  bool get isEmpty => _items.isEmpty;

  @override
  bool get isNotEmpty => _items.isNotEmpty;

  @override
  Iterator<T> get iterator => _items.iterator;

  /// Whether [element] is a member: Dafny's `element in s`. Constant time.
  @override
  bool contains(Object? element) => _items.contains(element);

  /// The members of this set or of [other]: Dafny's `s + t`.
  ///
  /// The result iterates this set's elements first, then those only in
  /// [other].
  ValueSet<T> union(ValueSet<T> other) {
    if (other.isEmpty) return this;
    if (isEmpty) return ValueSet<T>(other);
    final items = Set<T>.of(_items)..addAll(other._items);
    return items.length == length ? this : ValueSet._(items);
  }

  /// The members of this set that are also in [other]: Dafny's `s * t`.
  ///
  /// The result keeps this set's iteration order.
  ValueSet<T> intersection(ValueSet<Object?> other) {
    final items = <T>{
      for (final item in _items)
        if (other._items.contains(item)) item,
    };
    return items.length == length ? this : ValueSet._(items);
  }

  /// The members of this set that are not in [other]: Dafny's `s - t`.
  ///
  /// The result keeps this set's iteration order.
  ValueSet<T> difference(ValueSet<Object?> other) {
    final items = <T>{
      for (final item in _items)
        if (!other._items.contains(item)) item,
    };
    return items.length == length ? this : ValueSet._(items);
  }

  /// Whether every member of this set is in [other]: Dafny's `s <= t`.
  bool isSubsetOf(ValueSet<Object?> other) =>
      length <= other.length && _items.every(other._items.contains);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ValueSet<Object?> &&
        other.length == length &&
        _items.every(other._items.contains);
  }

  /// A hash of the elements that ignores their order. It is computed once
  /// and kept.
  @override
  late final int hashCode = Object.hashAllUnordered(_items);

  /// The elements in iteration order, as `{a, b, c}`.
  @override
  String toString() => '{${join(', ')}}';
}
