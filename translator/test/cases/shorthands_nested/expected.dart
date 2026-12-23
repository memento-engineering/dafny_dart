// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq;

extension type const Steps._(int _value) implements int {
  /// Creates a [Steps] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `0 <= value <= 1000`.
  factory(int value) {
    if (value >= 0 && value <= 1000) {
      return Steps._(value.withoutNegativeZero);
    }
    throw RangeError.range(value, 0, 1000, 'value');
  }
}

enum Light { red, amber, green }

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

final class const Lamp(final Light light, final ValueSeq<String> tags) {
  @override
  bool operator ==(Object other) =>
      other is Lamp && other.light == light && other.tags == tags;

  @override
  int get hashCode => Object.hash(Lamp, light, tags);

  @override
  String toString() => 'Lamp($light, $tags)';
}

bool matches(Light light, bool stop) =>
    light == (stop ? Light.red : Light.green);

bool differs(ValueSeq<String> tags, bool stop) =>
    tags !=
    switch (stop) {
      true => ValueSeq<String>.empty(),
      false => ValueSeq<String>(['go']),
    };

bool isDark(Lamp lamp, bool stop) =>
    lamp ==
    (stop ? Lamp(.red, .empty()) : Lamp(.green, ValueSeq<String>(['go'])));

bool holdsRed(Option<(Light, bool)> option) => switch (option) {
  Some(value: (.red, _)) => true,
  _ => false,
};

Lamp choose(bool stop, Light light) => Lamp(
  stop
      ? .red
      : switch (light) {
          .red => .amber,
          _ => .green,
        },
  .empty(),
);

Lamp settle(Lamp lamp, bool lit, Steps steps) {
  while (true) {
    if (steps == 0) {
      return lamp;
    }
    if (lit) {
      (lamp, lit, steps) = (
        Lamp(Light.red, ValueSeq<String>.empty()),
        lamp.light == Light.red,
        Steps._(steps - 1),
      );
      continue;
    }
    (lamp, lit, steps) = (
      Lamp(switch (lamp.light) {
        Light.red => Light.green,
        _ => Light.red,
      }, lamp.tags),
      true,
      Steps._(steps - 1),
    );
  }
}
