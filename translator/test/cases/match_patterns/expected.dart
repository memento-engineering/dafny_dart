// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

extension type const Level._(int _value) implements int {
  /// Creates a [Level] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `0 <= value <= 9`.
  factory(int value) {
    if (value >= 0 && value <= 9) {
      return Level._(value.withoutNegativeZero);
    }
    throw RangeError.range(value, 0, 9, 'value');
  }
}

enum Light { red, amber, green }

sealed class const Reading();

final class const Missing() extends Reading {
  @override
  bool operator ==(Object other) => other is Missing;

  @override
  int get hashCode => (Missing).hashCode;

  @override
  String toString() => 'Missing()';
}

final class const Measured(final Level level) extends Reading {
  @override
  bool operator ==(Object other) => other is Measured && other.level == level;

  @override
  int get hashCode => Object.hash(Measured, level);

  @override
  String toString() => 'Measured($level)';
}

final class const Named(final String name, final Light light) extends Reading {
  @override
  bool operator ==(Object other) =>
      other is Named && other.name == name && other.light == light;

  @override
  int get hashCode => Object.hash(Named, name, light);

  @override
  String toString() => 'Named($name, $light)';
}

String ofBool(bool flag) => switch (flag) {
  true => 'yes',
  false => 'no',
};

String ofLevel(Level level) => switch (level) {
  0 => 'off',
  9 => 'full',
  _ => 'partial',
};

Light ofText(String text) => switch (text) {
  'red' => .red,
  'amber' => .amber,
  _ => .green,
};

bool warns(Light light) => switch (light) {
  .red || .amber => true,
  .green => false,
};

Reading echo(Reading reading) => switch (reading) {
  Missing() => Measured(Level._(0)),
  final other => other,
};

bool agree(Light a, Light b) => switch ((a, b)) {
  (.red, .red) => true,
  (.amber, .amber) => true,
  (.green, .green) => true,
  _ => false,
};

String summary(Reading reading) => switch (reading) {
  Missing() => 'missing',
  Measured(level: 0) => 'off',
  Measured() => 'on',
  Named(name: 'main', light: .red) => 'main is red',
  Named(:final name, light: .red) => name,
  Named() => 'fine',
};
