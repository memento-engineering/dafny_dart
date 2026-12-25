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
    show Rational, ValueMap, ValueSeq, ValueSet, ValueString;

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
ValueSet<int> lettersOf(ValueString text) {
  ValueSet<int> acc = .empty();
  while (true) {
    if (text.isEmpty) {
      return acc;
    }
    acc = acc.union(ValueSet<int>([text[0]]));
    text = text.sublist(1);
  }
}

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

bool isAllSpaces(ValueString text) {
  while (true) {
    if (text.isEmpty) {
      return true;
    }
    if (text[0] != 0x20) {
      return false;
    }
    text = text.sublist(1);
  }
}

final class const Traced<T>(final T item) {
  @override
  bool operator ==(Object other) =>
      other is Traced<Object?> && other.item == item;

  @override
  int get hashCode => Object.hash(Traced, item);

  @override
  String toString() => 'Traced($item)';
}

T _keep<T>(T item) => item;

int kept(ValueString text) => text.isEmpty ? 0x20 : _keep<int>(text[0]);

Traced<int> tracedOf(ValueString text) => Traced<int>(kept(text));

final class const Box<T>(final ValueSeq<T> items) {
  @override
  bool operator ==(Object other) =>
      other is Box<Object?> && other.items == items;

  @override
  int get hashCode => Object.hash(Box, items);

  @override
  String toString() => 'Box($items)';
}

T _headOf<T>(ValueSeq<T> items, T fallback) =>
    items.isEmpty ? fallback : items[0];

ValueSeq<(int, int)> _pairs(ValueString text) =>
    text.length < 2 ? .empty() : ValueSeq<(int, int)>([(text[0], text[1])]);

(int, int) firstPair(ValueString text) =>
    _headOf<(int, int)>(_pairs(text), (0x2D /* - */, 0x2D /* - */));

Box<(int, int)> boxedPairs(ValueString text) => Box<(int, int)>(_pairs(text));

final class const Held<T>(final T item) {
  @override
  bool operator ==(Object other) =>
      other is Held<Object?> && other.item == item;

  @override
  int get hashCode => Object.hash(Held, item);

  @override
  String toString() => 'Held($item)';

  T get() => item;

  ValueSeq<T> listed() => ValueSeq<T>([item]);
}

Held<int> heldOf(ValueString text) => Held<int>(kept(text));

int gotOf(ValueString text) => heldOf(text).get();

ValueSeq<ValueString> listedOf(ValueString text) =>
    Held<ValueString>(text).listed();

final class const Initial(final int mark) {
  @override
  bool operator ==(Object other) => other is Initial && other.mark == mark;

  @override
  int get hashCode => Object.hash(Initial, mark);

  @override
  String toString() => 'Initial($mark)';

  bool _shows(int c) => mark == c;
}

bool hasDash(ValueString text) => Initial(kept(text))._shows(0x2D /* - */);

typedef Mark = int;

Mark firstOr(ValueString text) => text.isEmpty ? 0x2D /* - */ : text[0];

ValueString line(ValueString text) {
  final int mark = firstOr(text);
  return ValueString.fromCodePoints([mark, mark]);
}

extension type const Code._(int _value) implements int {
  /// Creates a [Code] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `0 <= value <= 127`.
  factory(int value) {
    if (value >= 0 && value <= 127) {
      return Code._(value.withoutNegativeZero);
    }
    throw RangeError.range(value, 0, 127, 'value');
  }
}

extension type const Digit._(int _value) implements int {
  /// Creates a [Digit] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `0 <= value <= 9`.
  factory(int value) {
    if (value >= 0 && value <= 9) {
      return Digit._(value.withoutNegativeZero);
    }
    throw RangeError.range(value, 0, 9, 'value');
  }
}

extension type const Step._(int _value) implements int {
  /// Creates a [Step] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `-10 <= value <= 10`.
  factory(int value) {
    if (value >= -10 && value <= 10) {
      return Step._(value.withoutNegativeZero);
    }
    throw RangeError.range(value, -10, 10, 'value');
  }
}

BigInt codeAt(ValueString text, BigInt index) =>
    BigInt.zero <= index && index < BigInt.from(text.length)
    ? BigInt.from(text[index.toInt()])
    : BigInt.from(-1);

bool isAscii(ValueString text) => text.length == 1 && text[0] < 128;

Code codeOf(ValueString text) => isAscii(text) ? Code._(text[0]) : Code._(0);

int fromCode(Code code) => code;

int fromInt(BigInt n) =>
    BigInt.zero <= n && n < BigInt.from(55_296) ? n.toInt() : 0x20;

int fromLength(ValueString text) => text.length < 128 ? text.length : 0x20;

int fromReal(Rational r) =>
    r == Rational.fromBigInt(r.floor()) &&
        (Rational(BigInt.zero, BigInt.one) <= r &&
            r < Rational(BigInt.from(128), BigInt.one))
    ? r.toBigInt().toInt()
    : 0x20;

Digit digitOf(ValueString text) =>
    text.length == 1 && (0x30 /* 0 */ <= text[0] && text[0] <= 0x39 /* 9 */ )
    ? Digit._((BigInt.from(text[0]) - BigInt.from(0x30 /* 0 */)).toInt())
    : Digit._(0);

Rational asReal(ValueString text) => text.isEmpty
    ? Rational(BigInt.zero, BigInt.one)
    : Rational.fromInt(text[0]);

bool startsWithCode(ValueString text, Code code) =>
    text.isNotEmpty && text[0] == code;

bool isSameCharacter(Code code, Digit digit) => switch (code) {
  0x20 => false,
  final c => c == digit,
};

int multiplied(Step a, Step b) =>
    BigInt.zero <= BigInt.from(a) * BigInt.from(b) &&
        BigInt.from(a) * BigInt.from(b) <= BigInt.from(10)
    ? (a * b).withoutNegativeZero
    : 0x20;

Step throughChar(Step a, Step b) =>
    BigInt.zero <= BigInt.from(a) * BigInt.from(b) &&
        BigInt.from(a) * BigInt.from(b) <= BigInt.from(10)
    ? Step._((a * b).withoutNegativeZero)
    : Step._(0);

Step throughCharAndInt(Step a, Step b) =>
    BigInt.zero <= BigInt.from(a) * BigInt.from(b) &&
        BigInt.from(a) * BigInt.from(b) <= BigInt.from(10)
    ? Step._((a * b).withoutNegativeZero)
    : Step._(0);

Step throughInt(Step a, Step b) =>
    BigInt.zero <= BigInt.from(a) * BigInt.from(b) &&
        BigInt.from(a) * BigInt.from(b) <= BigInt.from(10)
    ? Step._((a * b).withoutNegativeZero)
    : Step._(0);

sealed class const Token();

final class const Open() extends Token {
  @override
  bool operator ==(Object other) => other is Open;

  @override
  int get hashCode => (Open).hashCode;

  @override
  String toString() => 'Open()';
}

final class const Close() extends Token {
  @override
  bool operator ==(Object other) => other is Close;

  @override
  int get hashCode => (Close).hashCode;

  @override
  String toString() => 'Close()';
}

final class const Comma() extends Token {
  @override
  bool operator ==(Object other) => other is Comma;

  @override
  int get hashCode => (Comma).hashCode;

  @override
  String toString() => 'Comma()';
}

final class const Word(final ValueString text) extends Token {
  @override
  bool operator ==(Object other) => other is Word && other.text == text;

  @override
  int get hashCode => Object.hash(Word, text);

  @override
  String toString() => 'Word($text)';
}

final class const Sign(final int mark) extends Token {
  @override
  bool operator ==(Object other) => other is Sign && other.mark == mark;

  @override
  int get hashCode => Object.hash(Sign, mark);

  @override
  String toString() => 'Sign($mark)';
}

/// The tokens of [text], without the spaces and line feeds between them.
ValueSeq<Token> tokenize(ValueString text) => _tokensFrom(text, BigInt.zero);

ValueSeq<Token> _tokensFrom(ValueString text, BigInt at_) {
  ValueSeq<Token> acc = .empty();
  while (true) {
    if (at_ == BigInt.from(text.length)) {
      return acc;
    }
    switch (text[at_.toInt()]) {
      case 0x7B /* { */ :
        acc += ValueSeq<Token>([const Open()]);
        at_ = at_ + BigInt.one;
        continue;
      case 0x7D /* } */ :
        acc += ValueSeq<Token>([const Close()]);
        at_ = at_ + BigInt.one;
        continue;
      case 0x2C /* , */ :
        acc += ValueSeq<Token>([const Comma()]);
        at_ = at_ + BigInt.one;
        continue;
      case 0x20 || 0xA:
        at_ = at_ + BigInt.one;
        continue;
      case final c:
        if (_isLetter(c)) {
          final BigInt end = _wordEnd(text, at_ + BigInt.one);
          acc += ValueSeq<Token>([
            Word(text.sublist(at_.toInt(), end.toInt())),
          ]);
          at_ = end;
          continue;
        }
        acc += ValueSeq<Token>([Sign(c)]);
        at_ = at_ + BigInt.one;
        continue;
    }
  }
}

bool _isLetter(int c) =>
    0x61 /* a */ <= c && c <= 0x7A /* z */ ||
    0x41 /* A */ <= c && c <= 0x5A /* Z */;

BigInt _wordEnd(ValueString text, BigInt at_) {
  while (true) {
    if (at_ < BigInt.from(text.length) && _isLetter(text[at_.toInt()])) {
      at_ = at_ + BigInt.one;
      continue;
    }
    return at_;
  }
}

/// Whether the last token is an exclamation mark.
bool isShout(ValueString text) {
  final ValueSeq<Token> tokens = tokenize(text);
  if (tokens.isEmpty) {
    return false;
  }
  return switch (tokens[tokens.length - 1]) {
    Sign(mark: 0x21 /* ! */) => true,
    _ => false,
  };
}

/// What the first two characters stand for, where a backslash in front of an n is a line feed.
ValueString unescaped(ValueString text) {
  if (text.length < 2) {
    return text;
  }
  return switch ((text[0], text[1])) {
    (0x5C /* \ */, 0x6E /* n */) => ValueString('\n'),
    (0x5C /* \ */, final c) => ValueString.fromCodePoints([c]),
    (final c, _) => ValueString.fromCodePoints([c]),
  };
}
