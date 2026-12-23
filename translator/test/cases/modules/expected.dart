// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq;

/// One part of a path.
typedef Slug = String;

typedef Path = ValueSeq<Slug>;

final class const _Cursor(final Slug done, final Path todo) {
  @override
  bool operator ==(Object other) =>
      other is _Cursor && other.done == done && other.todo == todo;

  @override
  int get hashCode => Object.hash(_Cursor, done, todo);

  @override
  String toString() => '_Cursor($done, $todo)';
}

Slug join(Path path) => _finish(_Cursor('', path));

Slug _finish(_Cursor cursor) {
  while (true) {
    if (cursor.todo.isEmpty) {
      return cursor.done;
    }
    cursor = _Cursor(
      cursor.done + '/' + cursor.todo[0],
      cursor.todo.sublist(1),
    );
  }
}

bool isRoot(Path path) => path.isEmpty;

final class const Register(final Slug name, final ValueSeq<Path> paths) {
  @override
  bool operator ==(Object other) =>
      other is Register && other.name == name && other.paths == paths;

  @override
  int get hashCode => Object.hash(Register, name, paths);

  @override
  String toString() => 'Register($name, $paths)';
}

ValueSeq<Slug> names(Register register) => namesOf(register.paths);

ValueSeq<Slug> namesOf(ValueSeq<Path> paths) {
  ValueSeq<Slug> acc = .empty();
  while (true) {
    if (paths.isEmpty) {
      return acc;
    }
    acc += ValueSeq<String>([join(paths[0])]);
    paths = paths.sublist(1);
  }
}

bool hasRoot(Register register) => register.paths.any((path) => isRoot(path));
