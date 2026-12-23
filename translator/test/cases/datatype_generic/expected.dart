// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

sealed class Option<T> {
  const Option();
}

final class None<T> extends Option<T> {
  const None();

  @override
  bool operator ==(Object other) => other is None<Object?>;

  @override
  int get hashCode => (None).hashCode;

  @override
  String toString() => 'None()';
}

final class Some<T> extends Option<T> {
  const Some(this.value);

  final T value;

  @override
  bool operator ==(Object other) =>
      other is Some<Object?> && other.value == value;

  @override
  int get hashCode => Object.hash(Some, value);

  @override
  String toString() => 'Some($value)';
}

sealed class Result<T, E> {
  const Result();
}

final class Ok<T, E> extends Result<T, E> {
  const Ok(this.value);

  final T value;

  @override
  bool operator ==(Object other) =>
      other is Ok<Object?, Object?> && other.value == value;

  @override
  int get hashCode => Object.hash(Ok, value);

  @override
  String toString() => 'Ok($value)';
}

final class Err<T, E> extends Result<T, E> {
  const Err(this.error);

  final E error;

  @override
  bool operator ==(Object other) =>
      other is Err<Object?, Object?> && other.error == error;

  @override
  int get hashCode => Object.hash(Err, error);

  @override
  String toString() => 'Err($error)';
}

final class Box<T> {
  const Box(this.item);

  final T item;

  @override
  bool operator ==(Object other) => other is Box<Object?> && other.item == item;

  @override
  int get hashCode => Object.hash(Box, item);

  @override
  String toString() => 'Box($item)';
}

T getOr<T>(Option<T> option, T fallback) => switch (option) {
  None() => fallback,
  Some(:final value) => value,
};

Option<T> flatten<T>(Option<Option<T>> option) => switch (option) {
  Some(value: Some(:final value)) => Some<T>(value),
  _ => None<T>(),
};

Result<T, String> okOr<T>(Option<T> option, String error) => switch (option) {
  None() => Err<T, String>(error),
  Some(:final value) => Ok<T, String>(value),
};

T unbox<T>(Box<T> box) => box.item;

Box<Option<T>> rebox<T>(Option<Box<T>> option) => switch (option) {
  None() => Box<Option<T>>(None<T>()),
  Some(value: Box(:final item)) => Box<Option<T>>(Some<T>(item)),
};

bool isSome<T>(Option<T> option) => option is Some<T>;

Option<String> accepted() => Some<String>('accepted');

String acceptedOrEmpty(bool wanted) =>
    getOr<String>(wanted ? accepted() : const None<String>(), '');
