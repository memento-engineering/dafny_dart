// An example prints its results.
// ignore_for_file: avoid_print

import 'package:histories/histories.dart';

/// Edits a text three times, then walks back and forth through the edits.
void main() {
  var history = start('draft 1');
  history = record(history, 'draft 2');
  history = record(history, 'draft 3');

  history = undo(history);
  print(history.present); // draft 2
  print(canRedo(history)); // true

  history = redo(history);
  print(history.present); // draft 3
  print(history.past.toList()); // [draft 1, draft 2]

  // Recording after an undo drops what was undone.
  history = undo(history);
  history = record(history, 'draft 3b');
  print(canRedo(history)); // false
}
