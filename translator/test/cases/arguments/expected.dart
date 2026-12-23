// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

final class Link {
  const Link(this.from, this.to);

  final String from;

  final String to;

  @override
  bool operator ==(Object other) =>
      other is Link && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(Link, from, to);

  @override
  String toString() => 'Link($from, $to)';
}

String join(String first, String second) => first + '/' + second;

BigInt subtract(BigInt a, BigInt b) => a - b;

String swapped() => join('x', 'y');

BigInt three() => subtract(BigInt.from(5), BigInt.two);

Link made() => Link('x', 'y');

String mixed() => join('x', 'y');
