// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

sealed class const Lamp();

final class const Off() extends Lamp {
  @override
  bool operator ==(Object other) => other is Off;

  @override
  int get hashCode => (Off).hashCode;

  @override
  String toString() => 'Off()';
}

final class const On(final String level) extends Lamp {
  @override
  bool operator ==(Object other) => other is On && other.level == level;

  @override
  int get hashCode => Object.hash(On, level);

  @override
  String toString() => 'On($level)';
}

final class const Panel._(final Lamp _lamp, final String _name) {
  @override
  bool operator ==(Object other) =>
      other is Panel && other._lamp == _lamp && other._name == _name;

  @override
  int get hashCode => Object.hash(Panel, _lamp, _name);

  @override
  String toString() => 'Panel($_lamp, $_name)';
}

Panel build(Lamp lamp, String name) => Panel._(lamp, name);

/// The remedy: a new variable for the hidden field.
String again(Panel panel) {
  if (panel._lamp is On) {
    final Lamp lamp = panel._lamp;
    return switch (lamp) {
      Off() => 'off',
      On(:final level) => level,
    };
  }
  return 'none';
}

String againInside(Panel panel) {
  switch (panel._lamp) {
    case Off():
      return 'off';
    case On():
      final Lamp lamp = panel._lamp;
      return switch (lamp) {
        Off() => 'off again',
        On(:final level) => level,
      };
  }
}

/// The pattern leaves out the field that Dart knows.
String onlyName(Panel panel) {
  if (panel._lamp is On) {
    return switch (panel) {
      Panel(_name: '') => 'unnamed',
      Panel(_name: final name) => name,
    };
  }
  return 'none';
}

/// The same datatype as Panel, and Dart can look into it.
final class const Desk(final Lamp lamp, final String name) {
  @override
  bool operator ==(Object other) =>
      other is Desk && other.lamp == lamp && other.name == name;

  @override
  int get hashCode => Object.hash(Desk, lamp, name);

  @override
  String toString() => 'Desk($lamp, $name)';
}

String afterTest(Desk desk) {
  if (desk.lamp is On) {
    return switch (desk.lamp) {
      Off() => 'off',
      On(:final level) => level,
    };
  }
  return 'none';
}

String inCase(Desk desk) => switch (desk.lamp) {
  Off() => 'off',
  On() => switch (desk.lamp) {
    Off() => 'off again',
    On(:final level) => level,
  },
};

String inPattern(Desk desk) => switch (desk) {
  Desk(lamp: Off()) => 'off',
  Desk(lamp: On()) => switch (desk.lamp) {
    Off() => 'off again',
    On(:final level) => level,
  },
};

String inside(Desk desk) {
  if (desk.lamp is On) {
    return switch (desk) {
      Desk(lamp: Off()) => 'off',
      Desk(lamp: On(:final level)) => level,
    };
  }
  return 'none';
}

bool twice(Desk desk, bool flag) =>
    desk.lamp is On && (flag || desk.lamp is On);

bool never(Desk desk) => desk.lamp is On && desk.lamp == const Off();

String inPair((Lamp, String) pair) {
  if (pair.$1 is On) {
    return switch (pair.$1) {
      Off() => 'off',
      On(:final level) => level,
    };
  }
  return pair.$2;
}
