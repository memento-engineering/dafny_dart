// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

sealed class const Option<T>() {
  /// Returns [None] for null, and a [Some] of any other value.
  factory Option.fromNullable(T? value) =>
      value == null ? None<T>() : Some<T>(value);

  /// The value of a [Some], or null for [None].
  T? get orNull => switch (this) {
    None() => null,
    Some(:final value) => value,
  };

  T getOr(T fallback) => switch (this) {
    None() => fallback,
    Some(:final value) => value,
  };
}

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

sealed class const Legacy() {
  /// Returns [Unknown] for null, and a [Known] of any other value.
  factory Legacy.fromNullable(String? value) =>
      value == null ? const Unknown() : Known(id: value);

  /// The value of a [Known], or null for [Unknown].
  String? get orNull => switch (this) {
    Known(:final id) => id,
    Unknown() => null,
  };
}

final class const Known({required final String id}) extends Legacy {
  @override
  bool operator ==(Object other) => other is Known && other.id == id;

  @override
  int get hashCode => Object.hash(Known, id);

  @override
  String toString() => 'Known($id)';
}

final class const Unknown() extends Legacy {
  @override
  bool operator ==(Object other) => other is Unknown;

  @override
  int get hashCode => (Unknown).hashCode;

  @override
  String toString() => 'Unknown()';
}

Option<Option<String>> nested(bool known) => known
    ? Some<Option<String>>(const None<String>())
    : const None<Option<String>>();

final class const Plain(final String orNull) {
  @override
  bool operator ==(Object other) => other is Plain && other.orNull == orNull;

  @override
  int get hashCode => Object.hash(Plain, orNull);

  @override
  String toString() => 'Plain($orNull)';

  String fromNullable() => orNull;
}

sealed class const Choice() {
  /// Returns [Nothing] for null, and a [Picked] of any other value.
  factory Choice.fromNullable(String? value) =>
      value == null ? const Nothing() : Picked(value);

  /// The value of a [Picked], or null for [Nothing].
  String? get orNull => switch (this) {
    Nothing() => null,
    Picked(:final name) => name,
  };

  String _orNull() => switch (this) {
    Nothing() => '',
    Picked(:final name) => name,
  };

  String text() => _orNull();
}

final class const Nothing() extends Choice {
  @override
  bool operator ==(Object other) => other is Nothing;

  @override
  int get hashCode => (Nothing).hashCode;

  @override
  String toString() => 'Nothing()';
}

final class const Picked(final String name) extends Choice {
  @override
  bool operator ==(Object other) => other is Picked && other.name == name;

  @override
  int get hashCode => Object.hash(Picked, name);

  @override
  String toString() => 'Picked($name)';
}

Choice _fromNullable(String name) => Picked(name);

Choice chosen(String name) => _fromNullable(name);
