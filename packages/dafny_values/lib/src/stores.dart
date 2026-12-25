/// The growing storage that sequences share, and through them sets and maps.
/// Not exported.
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
/// A sequence made by the empty constructor has no store. It is empty and never
/// grows anything in place: adding to it gives the other operand or a copy of
/// it. So it can be a Dart constant, which every use of it shares.
///
/// Iterators hold a position and not a Dart iterator of the store, so growing
/// a store does not disturb an iteration that is under way.
///
/// Growing a store runs no code of the elements: nothing is hashed or compared.
/// An addition that is cut short, by a stack overflow for example, leaves
/// positions that belong to no value.
///
/// `ValueSet` and `ValueMap` keep their elements, keys and values in sequences,
/// and so share storage under these rules. They find an element through the trie
/// in `hash_trie.dart`, whose nodes never change once built: adding makes new
/// nodes on one path and shares the others. `==` and `hashCode` of elements,
/// which are foreign code, run only while finished nodes and filled positions
/// are read, never while a store grows. An addition makes its sequences first,
/// then the trie and then the value, so one that is cut short has published
/// nothing.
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
