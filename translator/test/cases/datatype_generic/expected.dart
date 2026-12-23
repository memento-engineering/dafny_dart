// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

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

sealed class const Result<T, E>();

final class const Ok<T, E>(final T value) extends Result<T, E> {
  @override
  bool operator ==(Object other) =>
      other is Ok<Object?, Object?> && other.value == value;

  @override
  int get hashCode => Object.hash(Ok, value);

  @override
  String toString() => 'Ok($value)';
}

final class const Err<T, E>(final E error) extends Result<T, E> {
  @override
  bool operator ==(Object other) =>
      other is Err<Object?, Object?> && other.error == error;

  @override
  int get hashCode => Object.hash(Err, error);

  @override
  String toString() => 'Err($error)';
}

final class const Box<T>(final T item) {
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
