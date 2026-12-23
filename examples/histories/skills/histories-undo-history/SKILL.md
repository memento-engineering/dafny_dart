---
name: histories-undo-history
description: >-
  Use when adding undo and redo to Dart or Flutter code with package:histories - keeping a History
  of values, recording changes, stepping back and forward, and enabling undo and redo buttons.
---

# Undo and redo with package:histories

`package:histories` is an undo history for any kind of value. It was written and proven in
Dafny and translated to Dart, so do not edit `lib/src/histories.g.dart`. It needs Dart 3.13 or
later (Flutter 3.47 or later).

## The API

```dart
import 'package:histories/histories.dart';

var history = start(initialDocument);      // History<Document>
history = record(history, editedDocument); // a new current value; clears redo
history = undo(history);                   // one step back
history = redo(history);                   // one step forward

history.present;      // the current value
canUndo(history);     // whether undo would change anything
canRedo(history);     // whether redo would change anything
```

To restore a saved history, construct it from its three parts: `past` (oldest first), `present`
and `future` (next to redo first). The package exports `ValueSeq`, so no other import is needed.

```dart
final restored = History(ValueSeq(['draft 1']), 'draft 2', .empty());
```

Every function returns a new `History`. Nothing is mutated, so keep the result:
`history = undo(history);`, never a bare `undo(history);`.

## What is proven

For every history, of any length and any contents:

- A new history has one value, with nothing to undo or redo.
- A recorded value is current, can be undone, and leaves nothing to redo.
- Undoing a recorded value gives back the value and the past from before it.
- When there is something to undo, `redo(undo(history)) == history`.
- When there is something to redo, `undo(redo(history)) == history`.
- Undo and redo never lose or reorder a value.
- `canUndo` is true exactly when `undo` would change the history, and `canRedo` exactly when
  `redo` would.

So there is no need to guard calls: `undo` on a history with nothing to undo returns it
unchanged. Use `canUndo` and `canRedo` only to enable and disable controls.

## Rules for callers

- **The value type must compare by content**: a string, number, enum, record, an immutable class
  with `==`, or a generated class. For a list, use `ValueSeq<T>`, not `List<T>`.
- **Do not record a value that has not changed.** `record` always adds a step.
- In Flutter, hold the `History` in your state object and replace it on every change:

  ```dart
  final history = ValueNotifier(start(''));

  void onChanged(String text) => history.value = record(history.value, text);
  void onUndo() => history.value = undo(history.value);
  ```

Do not test the rules above. Test your own code that decides when to record.
