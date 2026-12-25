// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
// Strings: code points
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart'
    show ValueMap, ValueSet, ValueString;

extension type const Count._(int _value) implements int {
  /// Creates a [Count] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `0 <= value <= 1000`.
  factory(int value) {
    if (value >= 0 && value <= 1000) {
      return Count._(value.withoutNegativeZero);
    }
    throw RangeError.range(value, 0, 1000, 'value');
  }
}

BigInt length(ValueString text) => BigInt.from(text.length);

bool isBlank(ValueString text) => text.isEmpty;

bool sameLength(ValueString a, ValueString b) => a.length == b.length;

Count counted(ValueString text) =>
    text.length <= 1000 ? Count._(text.length) : Count._(1000);

ValueString rest(ValueString text) => text.isEmpty ? text : text.sublist(1);

ValueString front(ValueString text, BigInt n) =>
    BigInt.zero <= n && n <= BigInt.from(text.length)
    ? text.sublist(0, n.toInt())
    : text;

ValueString between(ValueString text, BigInt a, BigInt b) =>
    BigInt.zero <= a && a <= b && b <= BigInt.from(text.length)
    ? text.sublist(a.toInt(), b.toInt())
    : .empty();

bool startsWith(ValueString text, ValueString start) => start.isPrefixOf(text);

bool startsLonger(ValueString text, ValueString start) =>
    start.isProperPrefixOf(text);

sealed class const Option<T>();

final class const None<T>() extends Option<T> {
  @override
  bool operator ==(Object other) => other is None<Object?>;

  @override
  int get hashCode => (None).hashCode;

  @override
  String toString() => 'None()';
}

final class const Some<T>(final T value) extends Option<T> {
  @override
  bool operator ==(Object other) =>
      other is Some<Object?> && other.value == value;

  @override
  int get hashCode => Object.hash(Some, value);

  @override
  String toString() => 'Some($value)';
}

/// The character at [index], or a question mark.
int at(ValueString text, BigInt index) =>
    BigInt.zero <= index && index < BigInt.from(text.length)
    ? text[index.toInt()]
    : 0x3F /* ? */;

bool hasSlash(ValueString text) => _holds(text, 0x2F /* / */);

bool lacksSlash(ValueString text) => _lacks(text, 0x2F /* / */);

bool hasEmoji(ValueString text) => _holds(text, 0x1F600);

bool _holds(ValueString text, int c) => text.contains(c);

bool _lacks(ValueString text, int c) => !text.contains(c);

ValueString bracketed(ValueString text) =>
    ValueString.fromCodePoints([0x5B /* [ */]) +
    text +
    ValueString.fromCodePoints([0x5D /* ] */]);

ValueString shown() => ValueString.fromCodePoints([0x1F600]);

ValueString written() => ValueString('\u{1F600}');

/// A space, a tab, a line feed, a quote, a backslash, a slash, a star, a tilde, a delete, an accented letter and an emoji.
ValueString marks() => ValueString.fromCodePoints([
  0x20,
  0x9,
  0xA,
  0x27 /* ' */,
  0x5C /* \ */,
  0x2F /* / */,
  0x2A /* * */,
  0x7E /* ~ */,
  0x7F,
  0xE9,
  0x1F600,
]);

bool isDigit(ValueString text) =>
    text.length == 1 && (0x30 /* 0 */ <= text[0] && text[0] <= 0x39 /* 9 */ );

bool isInside(ValueString text) =>
    text.length == 1 && text[0] > 0x61 /* a */ && text[0] < 0x7A /* z */;

bool isSpace(ValueString text) => text.length == 1 && text[0] == 0x20;

bool notSpace(ValueString text) =>
    text.length == 1 && text[0] != 0x20 && text[0] >= 0x21 /* ! */;

/// Every character of [text], once.
///
/// Recursive: a large input can overflow the stack.
ValueSet<int> lettersOf(ValueString text) => text.isEmpty
    ? .empty()
    : ValueSet<int>([text[0]]).union(lettersOf(text.sublist(1)));

ValueSet<int> _vowels() => ValueSet<int>([
  0x61 /* a */,
  0x65 /* e */,
  0x69 /* i */,
  0x6F /* o */,
  0x75 /* u */,
]);

bool onlyVowels(ValueString text) =>
    lettersOf(text).every((c) => _vowels().contains(c));

bool anyVowel(ValueString text) =>
    lettersOf(text).any((c) => _vowels().contains(c));

ValueSet<int> consonants(ValueString text) => ValueSet<int>([
  for (final c in lettersOf(text))
    if (0x61 /* a */ <= c && c <= 0x7A /* z */ && !_vowels().contains(c)) c,
]);

ValueMap<int, ValueString> names() => ValueMap<int, ValueString>({
  0x7B /* { */ : ValueString('open'),
  0x7D /* } */ : ValueString('close'),
});

ValueString nameOf(ValueString text) =>
    text.isNotEmpty && names().containsKey(text[0])
    ? names()[text[0]]
    : .empty();

Option<int> firstOf(ValueString text) =>
    text.isEmpty ? const None<int>() : Some<int>(text[0]);

int firstOrDash(ValueString text) => _getOr<int>(firstOf(text), 0x2D /* - */);

T _getOr<T>(Option<T> option, T fallback) => switch (option) {
  None() => fallback,
  Some(:final value) => value,
};

int laterOf(ValueString text) =>
    text.length < 2 ? 0x20 : _later<int>(text[0], text[1]);

T _later<T>(T first, T second) => ValueSeq<T>([first, second])[1];

typedef Mark = int;

Mark firstOr(ValueString text) => text.isEmpty ? 0x2D /* - */ : text[0];

ValueString line(ValueString text) {
  final int mark = firstOr(text);
  return ValueString.fromCodePoints([mark, mark]);
}
