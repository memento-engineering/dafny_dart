/// An immutable sequence that compares by content: Dafny's `seq<T>`.
///
/// Two sequences are equal when they have the same length and equal elements
/// at every index, whatever their type arguments. [hashCode] agrees with
/// `==`, so a sequence can be a member of a `ValueSet` and a key of a
/// `ValueMap`.
///
/// The elements must themselves be values: immutable, with `==` and
/// `hashCode` that follow their contents. Numbers other than NaN, strings,
/// booleans, enums, records of values, the collections of this library and
/// the classes that the translator emits all qualify. A Dart [List] does not.
///
/// A sequence is an [Iterable], so it works with `for`, spreads and the
/// usual `map`, `where` and `toList`.
final class ValueSeq<T> extends Iterable<T> {
  /// Creates a sequence holding [elements] in iteration order.
  ///
  /// The elements are copied, so a later change to [elements] does not show
  /// in the sequence. A `ValueSeq<T>` cannot change and is returned as it is.
  factory ValueSeq(Iterable<T> elements) {
    // Not `is` alone: a ValueSeq<int> is a ValueSeq<num>, but its `+` rejects
    // a ValueSeq<num>, so only a sequence of exactly T can stand in for one.
    if (elements is ValueSeq<T> && elements.runtimeType == ValueSeq<T>) {
      return elements;
    }
    final items = List<T>.of(elements, growable: false);
    return ValueSeq._(items, 0, items.length);
  }

  /// Creates the sequence with no elements.
  ValueSeq.empty() : this._(List<T>.empty(), 0, 0);

  ValueSeq._(this._items, this._start, this.length);

  /// The storage, shared with every slice taken from this sequence.
  final List<T> _items;

  /// Where this sequence starts in [_items].
  final int _start;

  /// The number of elements. Constant time.
  @override
  final int length;

  @override
  bool get isEmpty => length == 0;

  @override
  bool get isNotEmpty => length != 0;

  @override
  Iterator<T> get iterator => _ValueSeqIterator<T>(this);

  /// The element at [index], counting from zero.
  ///
  /// Throws a [RangeError] unless `0 <= index < length`.
  T operator [](int index) {
    RangeError.checkValidIndex(index, this, 'index', length);
    return _items[_start + index];
  }

  @override
  T elementAt(int index) => this[index];

  @override
  T get first => isEmpty ? throw StateError('No element') : _items[_start];

  @override
  T get last =>
      isEmpty ? throw StateError('No element') : _items[_start + length - 1];

  /// Whether some element equals [element].
  @override
  bool contains(Object? element) {
    final end = _start + length;
    for (var i = _start; i < end; i++) {
      if (_items[i] == element) return true;
    }
    return false;
  }

  /// The elements from [start], inclusive, to [end], exclusive.
  ///
  /// [end] defaults to [length]. This is Dafny's `s[start..end]`, with
  /// `s[start..]` as `sublist(start)` and `s[..end]` as `sublist(0, end)`.
  ///
  /// The result shares storage with this sequence, so it takes constant time
  /// and copies nothing. A short slice therefore keeps the storage of the
  /// long sequence it came from alive.
  ///
  /// Throws a [RangeError] unless `0 <= start <= end <= length`.
  ValueSeq<T> sublist(int start, [int? end]) {
    final stop = RangeError.checkValidRange(start, end, length);
    if (start == 0 && stop == length) return this;
    return ValueSeq._(_items, _start + start, stop - start);
  }

  /// The elements of this sequence followed by those of [other].
  ///
  /// The result is a new sequence; its cost is linear in its length.
  ValueSeq<T> operator +(ValueSeq<T> other) {
    if (other.isEmpty) return this;
    if (isEmpty) return ValueSeq<T>(other);
    final items = <T>[...this, ...other];
    return ValueSeq._(items, 0, items.length);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ValueSeq<Object?> || other.length != length) return false;
    for (var i = 0; i < length; i++) {
      if (_items[_start + i] != other._items[other._start + i]) return false;
    }
    return true;
  }

  /// A hash of the elements in order. It is computed once and kept.
  @override
  late final int hashCode = Object.hashAll(this);

  /// The elements in order, as `[a, b, c]`.
  @override
  String toString() => '[${join(', ')}]';
}

final class _ValueSeqIterator<T> implements Iterator<T> {
  _ValueSeqIterator(this._seq);

  final ValueSeq<T> _seq;
  int _next = 0;
  T? _current;

  @override
  T get current => _current as T;

  @override
  bool moveNext() {
    if (_next >= _seq.length) {
      _current = null;
      return false;
    }
    _current = _seq._items[_seq._start + _next];
    _next++;
    return true;
  }
}
