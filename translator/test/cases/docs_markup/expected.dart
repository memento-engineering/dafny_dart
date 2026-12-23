// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

/// Doc comments that Markdown would misread: a map\<string, int> outside code.
///
/// In code, `map<string, int>` and ``seq<`T>`` stay, and so do [group], [seq<int>] and
/// <https://dafny.org>; a [link\<T>](https://dafny.org) has text. A `code span that
/// runs over\<a> line` is text too. An escaped \<T> stays too, and 1 < 2 is no tag.
library;

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq;

/// Groups a map\<string, seq\<int>> by key; \</b> and \<!-- this --> are text.
bool group(bool x) => x;

/// Has code:
///
/// ```dafny
/// var m: map<string, int>;
/// ```
///
///     set<int>
///
/// After it, set\<int> is text again.
bool code(bool x) => x;

/// Hidden: \u{202E}back\u{202C}, zero\u{200B}width, line\u{2028}end. Seen: café 😀.
bool hidden(bool x) => x;

final class const Box<T>(
  /// A seq\<T>.
  final ValueSeq<T> items,
) {
  @override
  bool operator ==(Object other) =>
      other is Box<Object?> && other.items == items;

  @override
  int get hashCode => Object.hash(Box, items);

  @override
  String toString() => 'Box($items)';
}
