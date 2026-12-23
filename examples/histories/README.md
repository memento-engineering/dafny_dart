# histories

An undo history for any kind of value: record a value, undo, redo.

The library is written and proved in [Dafny](https://dafny.org), in
[`spec/histories.dfy`](spec/histories.dfy). The Dart in `lib/` is generated from that spec by
[dafny_dart](../../README.md). It is the worked example of
[the guide](../../docs/writing-a-verified-package.md).

## What is proved

For every history, of any length and any type of value:

- When there is something to undo, undo and then redo gives back the same history.
- When there is something to redo, redo and then undo gives back the same history.
- Undo and redo lose no value: the history holds the same values in the same order.
- A recorded value is the present one, can be undone, and leaves nothing to redo.
- `canUndo` and `canRedo` hold exactly when `undo` and `redo` would change the history.

The proof covers the logic. It does not cover the translator that writes the Dart or the
`dafny_values` library the Dart imports.

## Using it

```dart
import 'package:histories/histories.dart';

void main() {
  var history = start('draft 1');
  history = record(history, 'draft 2');

  history = undo(history);
  print(history.present); // draft 1
  print(canRedo(history)); // true

  history = redo(history);
  print(history.present); // draft 2
}
```

The values must compare by content. Strings, numbers, enums, records and generated classes do.
A Dart `List` does not, so wrap it in a `ValueSeq` first.

[`example/`](example/histories_example.dart) has a longer program.

## Requirements

Dart 3.13 or later (Flutter 3.47 or later).

## Changing it

Never edit `lib/src/histories.g.dart`. Change `spec/histories.dfy`, then translate again.
