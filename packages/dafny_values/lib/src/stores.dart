/// The growing storage that sequences share. Not exported.
///
/// ## Why sharing is safe
///
/// A `ValueSeq` is a store and a span: the range of positions in the store
/// that belong to the value. Several sequences may share one store. Everything
/// rests on one invariant:
///
/// > What a store holds at a position never changes, and the span of a value
/// > never reaches past the positions that were filled when it was made.
///
/// So nothing that happens to a store later can show in a value. Three things
/// keep the invariant, and each can be checked by reading:
///
/// 1. **A store only grows.** [SeqStore] has no operation that replaces or
///    removes an element. The list given to it is one that nothing else refers
///    to.
/// 2. **Only the value at the end grows a store.** An operation adds to a store
///    only if the span of its value ends where the store ends (or, to add at
///    the front, starts where the store starts). It then takes the new
///    positions for its result. Every other value, the older one it started
///    from included, no longer reaches that end and has to copy into a store
///    of its own. So no two values claim the same position differently.
/// 3. **A value looks at its span only.** Reading and iterating stop at the
///    span.
///
/// Iterators hold a position and not a Dart iterator of the store, so growing
/// a store does not disturb an iteration that is under way.
///
/// Growing a store runs no code of the elements: nothing is hashed or compared.
/// An addition that is cut short, by a stack overflow for example, leaves
/// positions that belong to no value.
///
/// `ValueSet` and `ValueMap` do not share storage. Each has a Dart collection of
/// its own that never changes once the value exists. Sharing there would mean a
/// hash table that changes in place while the `==` and `hashCode` of elements,
/// which are foreign code, can run and look into it.
library;

/// Elements at consecutive positions, growing at both ends.
///
/// The first element given is at position 0. Those added in front have
/// negative positions, so that adding moves nothing.
final class SeqStore<T> {
  /// Creates a store of [items], a growable list that the caller gives up.
  SeqStore(this._back);

  /// The elements at the positions 0, 1, 2 and so on.
  final List<T> _back;

  /// The elements at the positions -1, -2, -3 and so on.
  final List<T> _front = [];

  /// The number of elements.
  int get length => _front.length + _back.length;

  /// The position of the first element, or 0 when there is none.
  ///
  /// Not `-_front.length`, which JavaScript makes `-0.0` for an empty list.
  int get start => 0 - _front.length;

  /// The position after the last element.
  int get end => _back.length;

  /// The element at [position], which must be filled.
  T operator [](int position) =>
      position >= 0 ? _back[position] : _front[-1 - position];

  /// Adds [item] after the last element.
  void addLast(T item) => _back.add(item);

  /// Adds [item] before the first element.
  void addFirst(T item) => _front.add(item);
}
