/// The index through which sets and maps find their elements. Not exported.
///
/// A `ValueSet` keeps its elements in a sequence, and a `ValueMap` its keys. A
/// [HashTrie] leads from the hash of an element to its position in that
/// sequence. It does not hold the element itself.
///
/// ## Why sharing is safe
///
/// Many tries share nodes: adding makes new nodes on the path to the new entry
/// and refers to the old ones everywhere else. Everything rests on one
/// invariant:
///
/// > A node never changes after its constructor returns.
///
/// Every field is final, and no list is written once a node holds it. Two
/// things follow, and a hash table that changes in place has neither:
///
/// 1. **Code of the elements sees finished nodes only.** Their `==` and
///    `hashCode` are foreign code, which can look into the very collection that
///    is being added to. `hashCode` runs before a trie is entered, `==` runs
///    while [HashTrie.find] reads, and [HashTrie.adding] runs neither.
/// 2. **An addition that is cut short has published nothing.** A stack
///    overflow, for example, loses the new nodes, and no value refers to them.
///
/// ## Shape
///
/// Each level of branches uses five bits of the hash, the lowest first, and six
/// levels use all 30. Entries whose 30 bits are all equal share a bucket.
/// Elements whose hash codes are all equal are therefore found by a linear
/// search.
library;

import 'value_seq.dart';

/// An immutable index from the hashes of elements to their positions.
final class HashTrie {
  /// The trie with no entries.
  const HashTrie.empty() : _root = const _Branch(0, []);

  const HashTrie._(this._root);

  /// Creates the index of [distinct], whose elements get the positions 0, 1, 2
  /// and so on.
  ///
  /// No two of the elements may be equal.
  factory HashTrie.of(Iterable<Object?> distinct) {
    var trie = const HashTrie.empty();
    var position = 0;
    for (final element in distinct) {
      trie = trie.adding(hashOf(element), position);
      position++;
    }
    return trie;
  }

  final _Branch _root;

  /// The hash under which [element] is stored: 30 bits of its `hashCode`.
  ///
  /// This is the only place that calls `hashCode`.
  static int hashOf(Object? element) => element.hashCode & 0x3fffffff;

  /// The position in [elements] of the one that equals [element], or -1.
  ///
  /// [hash] must be `hashOf(element)`, and [elements] the sequence that this
  /// trie is the index of. Only elements stored under [hash] are compared.
  int find(ValueSeq<Object?> elements, Object? element, int hash) =>
      _root.find(elements, element, hash, 0);

  /// This index with one more entry: an element with this [hash] at
  /// [position].
  ///
  /// Call it only for an element that [find] did not find, with the length of
  /// the sequence before the element was added as its [position]. It runs no
  /// code of any element.
  HashTrie adding(int hash, int position) =>
      HashTrie._(_root.adding(hash, position, 0));
}

/// A part of a trie. [find] and [adding] get the number of bits of the hash
/// that the path to this node has used, as `shift`.
sealed class _Node {
  const _Node();

  int find(ValueSeq<Object?> elements, Object? element, int hash, int shift);

  _Node adding(int hash, int position, int shift);
}

/// One element, with its whole hash, so that it is never hashed again.
final class _Entry extends _Node {
  const _Entry(this.hash, this.position);

  final int hash;
  final int position;

  @override
  int find(ValueSeq<Object?> elements, Object? element, int hash, int shift) =>
      this.hash == hash && elements[position] == element ? position : -1;

  @override
  _Node adding(int hash, int position, int shift) => shift == 30
      ? _Bucket([this.position, position])
      : _Branch(1 << ((this.hash >> shift) & 31), [
          this,
        ]).adding(hash, position, shift);
}

/// The elements that share one hash.
///
/// It exists only where the path has used all 30 bits, so the hash looked for
/// is the hash of every element here, and none is stored.
final class _Bucket extends _Node {
  const _Bucket(this.positions);

  final List<int> positions;

  @override
  int find(ValueSeq<Object?> elements, Object? element, int hash, int shift) {
    for (final position in positions) {
      if (elements[position] == element) return position;
    }
    return -1;
  }

  @override
  _Bucket adding(int hash, int position, int shift) =>
      _Bucket([...positions, position]);
}

/// Up to 32 nodes, told apart by five bits of the hash.
final class _Branch extends _Node {
  const _Branch(this.bitmap, this.children);

  /// Has bit `i` set when there is a child for the five bits `i`.
  final int bitmap;

  /// The children there are, in the order of their bits.
  final List<_Node> children;

  @override
  int find(ValueSeq<Object?> elements, Object? element, int hash, int shift) {
    final bit = 1 << ((hash >> shift) & 31);
    if ((bitmap & bit) == 0) return -1;
    final child = children[_countBits(bitmap & (bit - 1))];
    return child.find(elements, element, hash, shift + 5);
  }

  @override
  _Branch adding(int hash, int position, int shift) {
    final bit = 1 << ((hash >> shift) & 31);
    final at = _countBits(bitmap & (bit - 1));
    if ((bitmap & bit) == 0) {
      return _Branch(bitmap | bit, [
        ...children.take(at),
        _Entry(hash, position),
        ...children.skip(at),
      ]);
    }
    return _Branch(bitmap, [
      for (var i = 0; i < children.length; i++)
        i == at ? children[i].adding(hash, position, shift + 5) : children[i],
    ]);
  }
}

/// The number of bits set in [bits], which has 32.
///
/// Without a multiplication, which would lose bits as JavaScript.
int _countBits(int bits) {
  final pairs = (bits & 0x55555555) + ((bits >> 1) & 0x55555555);
  final nibbles = (pairs & 0x33333333) + ((pairs >> 2) & 0x33333333);
  final bytes = (nibbles & 0x0f0f0f0f) + ((nibbles >> 4) & 0x0f0f0f0f);
  final halves = bytes + (bytes >> 8);
  return (halves + (halves >> 16)) & 63;
}
