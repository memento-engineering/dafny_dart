/// Pins the public members of sequences, sets and maps: their names and
/// signatures.
///
/// Verified packages and the translator are written against them, so a change
/// here is a change for every user of the library.
@TestOn('vm')
library;

import 'dart:io';

import 'package:test/test.dart';

final _opensType = RegExp(r'^(?:\w+ )*(?:class|mixin|enum|extension)\b.* \{$');

/// Lines that declare nothing: blank ones, comments, annotations, directives
/// and the closing brackets of what came before.
final _skipped = RegExp(
  r'^\s*(?:$|//|@|[})\]]|(?:import|export|library|part)\b)',
);

/// Where the declaration on a line ends and its body or initializer begins.
final _end = RegExp(r' \{|=>|(?<= )[=:](?= |$)|;');

/// The public declarations of [source], each as its first line gives it.
///
/// It relies on the form that `dart format` gives: a top-level declaration has
/// no indentation, a member has two spaces, and a type ends with a line that is
/// a bracket alone.
List<String> _publicDeclarations(String source) {
  final found = <String>[];
  var inType = false;
  for (final line in source.split('\n')) {
    final topLevel = !line.startsWith(' ');
    if (topLevel && line == '}') inType = false;
    if (_skipped.hasMatch(line)) continue;
    if (!topLevel && !(inType && RegExp(r'^  \S').hasMatch(line))) continue;
    if (_opensType.hasMatch(line)) inType = true;
    final declaration = line.split(_end).first.trim();
    final name = declaration.split('(').first.split(' ').last;
    if (name.startsWith('_') || name.contains('._')) continue;
    found.add(declaration);
  }
  return found;
}

void main() {
  List<String> declarationsOf(String file) =>
      _publicDeclarations(File('lib/src/$file').readAsStringSync());

  test('ValueSeq has the public members it always had', () {
    expect(
      declarationsOf('value_seq.dart'),
      unorderedEquals([
        'final class ValueSeq<T> extends Iterable<T>',
        'factory ValueSeq(Iterable<T> elements)',
        'const ValueSeq.empty()',
        'final int length',
        'bool get isEmpty',
        'bool get isNotEmpty',
        'Iterator<T> get iterator',
        'T operator [](int index)',
        'T elementAt(int index)',
        'T get first',
        'T get last',
        'bool contains(Object? element)',
        'ValueSeq<T> sublist(int start, [int? end])',
        'ValueSeq<T> operator +(ValueSeq<T> other)',
        'bool operator ==(Object other)',
        'int get hashCode',
        'String toString()',
        // The private class of its iterators.
        'final class _ValueSeqIterator<T> implements Iterator<T>',
        'T get current',
        'bool moveNext()',
      ]),
    );
  });

  test('ValueSet has the public members it always had', () {
    expect(
      declarationsOf('value_set.dart'),
      unorderedEquals([
        'final class ValueSet<T> extends Iterable<T>',
        'factory ValueSet(Iterable<T> elements)',
        'const ValueSet.empty()',
        'int get length',
        'bool get isEmpty',
        'bool get isNotEmpty',
        'Iterator<T> get iterator',
        'bool contains(Object? element)',
        'ValueSet<T> union(ValueSet<T> other)',
        'ValueSet<T> intersection(ValueSet<Object?> other)',
        'ValueSet<T> difference(ValueSet<Object?> other)',
        'bool isSubsetOf(ValueSet<Object?> other)',
        'bool operator ==(Object other)',
        'int get hashCode',
        'String toString()',
      ]),
    );
  });

  test('ValueMap has the public members it always had', () {
    expect(
      declarationsOf('value_map.dart'),
      unorderedEquals([
        'final class ValueMap<K, V>',
        'factory ValueMap(Map<K, V> entries)',
        'const ValueMap.empty()',
        'int get length',
        'bool get isEmpty',
        'bool get isNotEmpty',
        'bool containsKey(Object? key)',
        'V operator [](Object? key)',
        'V? lookup(Object? key)',
        'ValueMap<K, V> withEntry(K key, V value)',
        'ValueSet<K> get keys',
        'Iterable<V> get values',
        'Iterable<MapEntry<K, V>> get entries',
        'Map<K, V> toMap()',
        'bool operator ==(Object other)',
        'int get hashCode',
        'String toString()',
      ]),
    );
  });

  test('the library does not export the cell of a computed result', () {
    final library = File('lib/dafny_values.dart').readAsStringSync();
    expect(library, contains("export 'src/value_seq.dart'"));
    expect(library, isNot(contains('memo.dart')));
  });
}
