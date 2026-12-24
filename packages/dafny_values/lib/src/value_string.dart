import 'value_seq.dart';

/// An immutable string of Unicode scalar values that compares by content:
/// Dafny's `string`, as the sequence of characters it is there.
///
/// Every element is a Unicode scalar value: a number from 0 to 0x10FFFF that
/// is not from 0xD800 to 0xDFFF. No `ValueString` can hold anything else.
///
/// A Dart [String] counts UTF-16 code units. The string of one emoji has
/// length 1 here, as in Dafny, and length 2 there, so an index into the one
/// is not an index into the other.
///
/// A `ValueString` equals only another `ValueString`, never a [String] or a
/// `ValueSeq<int>`. [hashCode] agrees with `==`, so a string can be a member
/// of a `ValueSet` and a key of a `ValueMap`.
///
/// It is not an [Iterable]: iterate [codePoints].
///
/// Strings share storage as a [ValueSeq] does, so a slice copies nothing and
/// a loop can build a string piece by piece.
final class ValueString {
  /// Creates the string of the Unicode scalar values of [text].
  ///
  /// Throws a [FormatException] when [text] has a surrogate that is not half
  /// of a pair. The exception carries [text] and the offset of that surrogate
  /// in code units.
  factory ValueString(String text) {
    var offset = 0;
    // `runes` joins each pair, so a surrogate it gives is a lone one.
    for (final codePoint in text.runes) {
      if (_isSurrogate(codePoint)) {
        throw FormatException('A lone surrogate', text, offset);
      }
      offset += codePoint > 0xFFFF ? 2 : 1;
    }
    return ValueString._(ValueSeq<int>(text.runes));
  }

  /// Creates a string holding [codePoints] in iteration order.
  ///
  /// The elements are copied, as by [ValueSeq.new].
  ///
  /// Throws an [ArgumentError] when one of them is not a Unicode scalar value.
  factory ValueString.fromCodePoints(Iterable<int> codePoints) {
    // Copied before the check, so that what is checked is what is kept.
    final kept = ValueSeq<int>(codePoints);
    for (final codePoint in kept) {
      if (!_isScalarValue(codePoint)) {
        throw ArgumentError.value(
          codePoint,
          'codePoints',
          'not a Unicode scalar value',
        );
      }
    }
    return ValueString._(kept);
  }

  /// Creates the string with no elements.
  ValueString.empty() : this._(ValueSeq<int>.empty());

  /// Creates a string of [codePoints], which the caller knows to be Unicode
  /// scalar values.
  ValueString._(this.codePoints);

  /// The Unicode scalar values of this string, in order.
  final ValueSeq<int> codePoints;

  /// The number of Unicode scalar values. Constant time.
  int get length => codePoints.length;

  /// Whether this string has no elements.
  bool get isEmpty => codePoints.isEmpty;

  /// Whether this string has at least one element.
  bool get isNotEmpty => codePoints.isNotEmpty;

  /// The Unicode scalar value at [index], counting from zero.
  ///
  /// Throws a [RangeError] unless `0 <= index < length`.
  int operator [](int index) => codePoints[index];

  /// The part from [start], inclusive, to [end], exclusive.
  ///
  /// [end] defaults to [length]. The result shares storage with this string,
  /// as in [ValueSeq.sublist], so it takes constant time.
  ///
  /// Throws a [RangeError] unless `0 <= start <= end <= length`.
  ValueString sublist(int start, [int? end]) =>
      ValueString._(codePoints.sublist(start, end));

  /// This string followed by [other].
  ///
  /// It shares storage and copies as [ValueSeq.+] does: a loop that appends to
  /// its last result takes amortised constant time per element.
  ValueString operator +(ValueString other) =>
      ValueString._(codePoints + other.codePoints);

  /// Whether some element of this string is [codePoint].
  bool contains(int codePoint) => codePoints.contains(codePoint);

  /// Whether [other] starts with this string: Dafny's `s <= t`.
  ///
  /// True also when the two are equal.
  bool isPrefixOf(ValueString other) =>
      length <= other.length &&
      codePoints == other.codePoints.sublist(0, length);

  /// Whether [other] starts with this string and is longer: Dafny's `s < t`.
  bool isProperPrefixOf(ValueString other) =>
      length < other.length && isPrefixOf(other);

  @override
  bool operator ==(Object other) =>
      other is ValueString && other.codePoints == codePoints;

  /// A hash of the elements in order. It is computed once and kept.
  @override
  int get hashCode => codePoints.hashCode;

  /// The text as a Dart [String]. Linear time.
  @override
  String toString() => String.fromCharCodes(codePoints);
}

bool _isSurrogate(int codePoint) => codePoint >= 0xD800 && codePoint <= 0xDFFF;

bool _isScalarValue(int codePoint) =>
    codePoint >= 0 && codePoint <= 0x10FFFF && !_isSurrogate(codePoint);
