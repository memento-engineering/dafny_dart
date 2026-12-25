import 'memo.dart';
import 'stores.dart';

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
///
/// Sequences share storage where they can, so that slices cost nothing and a
/// loop can build a sequence element by element; see [sublist] and [+]. No
/// sequence ever changes: `stores.dart` says why.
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
    return ValueSeq._own(List<T>.of(elements));
  }

  /// Creates the sequence with no elements, which can be a Dart constant.
  ///
  /// It has no storage, so nothing can grow in it. It keeps no [hashCode]
  /// either, because computing that takes constant time here.
  const ValueSeq.empty() : _store = null, _start = 0, length = 0, _hash = null;

  /// Creates a sequence of [items], a growable list the caller gives up.
  ValueSeq._own(List<T> items) : this._(SeqStore<T>(items), 0, items.length);

  ValueSeq._(SeqStore<T> this._store, this._start, this.length)
    : _hash = Memo<int>();

  /// The storage, shared with slices of this sequence and with sequences
  /// that continue it.
  ///
  /// Null exactly for a value of [ValueSeq.empty]. So only code that has an
  /// element to read or to add may use it.
  final SeqStore<T>? _store;

  /// The position in [_store] at which this sequence starts.
  final int _start;

  /// The number of elements. Constant time.
  @override
  final int length;

  /// The hash, once it was asked for. No other value has this cell, and a
  /// value of [ValueSeq.empty] has none.
  final Memo<int>? _hash;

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
    return _store![_start + index];
  }

  @override
  T elementAt(int index) => this[index];

  @override
  T get first => isEmpty ? throw StateError('No element') : _store![_start];

  @override
  T get last =>
      isEmpty ? throw StateError('No element') : _store![_start + length - 1];

  /// Whether some element equals [element].
  @override
  bool contains(Object? element) {
    final end = _start + length;
    for (var i = _start; i < end; i++) {
      if (_store![i] == element) return true;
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
    return ValueSeq._(_store!, _start + start, stop - start);
  }

  /// The elements of this sequence followed by those of [other].
  ///
  /// The first continuation of a sequence shares its storage and costs only
  /// the elements added: a loop that appends to its last result, or puts
  /// elements in front of it, takes amortised constant time per element. When
  /// both operands allow this, the shorter one is added to the longer one.
  ///
  /// Otherwise both are copied and the cost is linear in the length of the
  /// result. A sequence cannot be continued at an end where it already was, at
  /// an end where a slice left something out, or when it is less than half of
  /// its storage; nor can elements go in front of a sequence with a narrower
  /// type argument. The copy can be continued in turn.
  ///
  /// A sequence that was continued keeps the storage of its continuations
  /// alive.
  ValueSeq<T> operator +(ValueSeq<T> other) {
    if (other.isEmpty) return this;
    if (isEmpty) return ValueSeq<T>(other);
    // Neither is empty from here on, so both have a store.
    final store = _store!;
    final otherStore = other._store!;
    final total = length + other.length;
    final canAppend = store.end == _start + length && _isWorthSharing;
    if (!canAppend || length < other.length) {
      // The storage of a ValueSeq<int> cannot take the elements of a
      // ValueSeq<num>, so only a sequence of exactly T can be added to.
      final canPrepend =
          otherStore.start == other._start &&
          other._isWorthSharing &&
          other.runtimeType == ValueSeq<T>;
      if (canPrepend) {
        for (var i = length - 1; i >= 0; i--) {
          otherStore.addFirst(store[_start + i]);
        }
        return ValueSeq._(otherStore, other._start - length, total);
      }
    }
    if (canAppend) {
      for (var i = 0; i < other.length; i++) {
        store.addLast(otherStore[other._start + i]);
      }
      return ValueSeq._(store, _start, total);
    }
    return ValueSeq._own([...this, ...other]);
  }

  /// Whether this sequence, which has an element, is at least half of its
  /// storage.
  ///
  /// Without this test a queue, which drops an element in front for each one
  /// it appends, would keep every element it ever held alive. The copy costs
  /// no more than the dropped elements did, so the time stays amortised
  /// constant.
  bool get _isWorthSharing => 2 * length >= _store!.length;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ValueSeq<Object?> || other.length != length) return false;
    for (var i = 0; i < length; i++) {
      if (_store![_start + i] != other._store![other._start + i]) return false;
    }
    return true;
  }

  /// A hash of the elements in order. It is computed once and kept.
  @override
  int get hashCode {
    final hash = _hash;
    if (hash == null) return Object.hashAll(this);
    return hash.value ??= Object.hashAll(this);
  }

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
    _current = _seq._store![_seq._start + _next];
    _next++;
    return true;
  }
}
