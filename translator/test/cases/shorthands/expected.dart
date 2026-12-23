// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart'
    show ValueMap, ValueSeq, ValueSet;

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

typedef Signal = Light;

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

final class const Lamp(
  final String name,
  final Light light,
  final ValueSeq<String> tags,
) {
  @override
  bool operator ==(Object other) =>
      other is Lamp &&
      other.name == name &&
      other.light == light &&
      other.tags == tags;

  @override
  int get hashCode => Object.hash(Lamp, name, light, tags);

  @override
  String toString() => 'Lamp($name, $light, $tags)';
}

Light start() => .red;

Signal pick(bool first) => first ? .red : .green;

Light after(Light light) => switch (light) {
  .red => .green,
  .amber => .red,
  .green => .amber,
};

ValueSeq<String> noTags() => .empty();

ValueMap<String, Lamp> noLamps() => .empty();

ValueSet<Light> warm(Light light) =>
    light == .green ? .empty() : ValueSet<Light>([light]);

ValueSeq<Light> twice(Light light) {
  final Light first = .red;
  final ValueSeq<Light> none = .empty();
  return none + ValueSeq<Light>([first, light]);
}

Lamp dark(String name) => Lamp(name, .red, .empty());

Light afterRed() => after(.red);

bool isRed(Light light) => light == .red;

bool isLit(Lamp lamp) => lamp.light != .red;

bool isUntagged(Lamp lamp) => lamp.tags == .empty();

bool anyRed(ValueSeq<Light> lights) => lights.any((light) => light == .red);

bool bothRed(Light a, Light b) => switch ((a, b)) {
  (.red, .red) => true,
  _ => false,
};

bool isRedLamp(Lamp lamp) => switch (lamp) {
  Lamp(light: .red) => true,
  _ => false,
};

bool redIs(Light light) => Light.red == light;

T getOr<T>(Option<T> option, T fallback) => switch (option) {
  None() => fallback,
  Some(:final value) => value,
};

Light orRed(Option<Light> option) => getOr<Light>(option, Light.red);

Option<Light> someRed() => Some<Light>(Light.red);

bool holdsRed(Option<Light> option) => switch (option) {
  Some(value: Light.red) => true,
  _ => false,
};

ValueSeq<Light> both() => ValueSeq<Light>([Light.red, Light.green]);

ValueMap<Light, Light> keyed(Light light) =>
    ValueMap<Light, Light>({Light.red: light});

(Light, ValueSeq<String>) pair() => (Light.red, ValueSeq<String>.empty());

ValueSeq<String> joined(ValueSeq<String> tags) =>
    tags + ValueSeq<String>.empty();

bool hasRed(ValueSeq<Light> lights) => lights.contains(Light.red);

Light settle(Light light, ValueSeq<String> tags, Steps steps) {
  while (true) {
    if (steps == 0) {
      return light;
    }
    (light, tags, steps) = (
      Light.red,
      ValueSeq<String>.empty(),
      Steps._(steps - 1),
    );
  }
}
