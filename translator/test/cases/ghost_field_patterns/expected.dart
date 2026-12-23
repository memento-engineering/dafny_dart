// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

sealed class const Origin();

final class const Typed() extends Origin {
  @override
  bool operator ==(Object other) => other is Typed;

  @override
  int get hashCode => (Typed).hashCode;

  @override
  String toString() => 'Typed()';
}

final class const Read(final BigInt line) extends Origin {
  @override
  bool operator ==(Object other) => other is Read && other.line == line;

  @override
  int get hashCode => Object.hash(Read, line);

  @override
  String toString() => 'Read($line)';
}

final class const Tagged(final String name, final bool live) {
  @override
  bool operator ==(Object other) =>
      other is Tagged && other.name == name && other.live == live;

  @override
  int get hashCode => Object.hash(Tagged, name, live);

  @override
  String toString() => 'Tagged($name, $live)';
}

enum Mark { set_, clear }

String show(Tagged tagged) => switch (tagged) {
  Tagged(:final name, live: true) => name,
  Tagged(:final name, live: false) => '(' + name + ')',
};

bool isSet(Mark mark) => switch (mark) {
  .set_ => true,
  .clear => false,
};
