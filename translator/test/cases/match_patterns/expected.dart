// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

extension type Level._(int _value) implements int {
  /// Creates a [Level] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `0 <= value <= 9`.
  Level(int value)
    : this._(RangeError.checkValueInInterval(value, 0, 9, 'value'));
}

enum Light { red, amber, green }

sealed class Reading {
  const Reading();
}

final class Missing extends Reading {
  const Missing();

  @override
  bool operator ==(Object other) => other is Missing;

  @override
  int get hashCode => (Missing).hashCode;

  @override
  String toString() => 'Missing()';
}

final class Measured extends Reading {
  const Measured(this.level);

  final Level level;

  @override
  bool operator ==(Object other) => other is Measured && other.level == level;

  @override
  int get hashCode => Object.hash(Measured, level);

  @override
  String toString() => 'Measured($level)';
}

final class Named extends Reading {
  const Named(this.name, this.light);

  final String name;

  final Light light;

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
  'red' => Light.red,
  'amber' => Light.amber,
  _ => Light.green,
};

bool warns(Light light) => switch (light) {
  Light.red || Light.amber => true,
  Light.green => false,
};

Reading echo(Reading reading) => switch (reading) {
  Missing() => Measured(Level._(0)),
  final other => other,
};

bool agree(Light a, Light b) => switch ((a, b)) {
  (Light.red, Light.red) => true,
  (Light.amber, Light.amber) => true,
  (Light.green, Light.green) => true,
  _ => false,
};

String summary(Reading reading) => switch (reading) {
  Missing() => 'missing',
  Measured(level: 0) => 'off',
  Measured() => 'on',
  Named(name: 'main', light: Light.red) => 'main is red',
  Named(:final name, light: Light.red) => name,
  Named() => 'fine',
};
