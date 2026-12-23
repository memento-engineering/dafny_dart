// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: histories.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

/// An undo history for any kind of value.
library;

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq;

/// What came before, the current value, and what was undone.
/// [past] is oldest first. [future] has the next value to redo first.
final class const History<T>(
  final ValueSeq<T> past,
  final T present,
  final ValueSeq<T> future,
) {
  @override
  bool operator ==(Object other) =>
      other is History<Object?> &&
      other.past == past &&
      other.present == present &&
      other.future == future;

  @override
  int get hashCode => Object.hash(History, past, present, future);

  @override
  String toString() => 'History($past, $present, $future)';
}

/// A history that holds only [value].
History<T> start<T>(T value) => History<T>(.empty(), value, .empty());

/// Makes [value] current. Anything undone before this can no longer be redone.
History<T> record<T>(History<T> history, T value) =>
    History<T>(history.past + ValueSeq<T>([history.present]), value, .empty());

/// Whether there is a change to undo.
bool canUndo<T>(History<T> history) => history.past.isNotEmpty;

/// Whether there is a change to redo.
bool canRedo<T>(History<T> history) => history.future.isNotEmpty;

/// Steps back once. A history with nothing to undo comes back unchanged.
History<T> undo<T>(History<T> history) => history.past.isEmpty
    ? history
    : History<T>(
        history.past.sublist(0, history.past.length - 1),
        history.past[history.past.length - 1],
        ValueSeq<T>([history.present]) + history.future,
      );

/// Steps forward once. A history with nothing to redo comes back unchanged.
History<T> redo<T>(History<T> history) => history.future.isEmpty
    ? history
    : History<T>(
        history.past + ValueSeq<T>([history.present]),
        history.future[0],
        history.future.sublist(1),
      );
