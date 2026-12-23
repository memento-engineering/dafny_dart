import 'package:histories/histories.dart';
import 'package:test/test.dart';

// Dafny proved the rules for every history. These few examples show how the
// generated API is called, and would catch a package that is wired up wrong.
void main() {
  test('record makes a value current and keeps the one before it', () {
    final history = record(start('draft 1'), 'draft 2');

    expect(history.present, 'draft 2');
    expect(history.past.toList(), ['draft 1']);
    expect(canUndo(history), isTrue);
    expect(canRedo(history), isFalse);
  });

  test('undo steps back and redo steps forward again', () {
    final written = record(record(start('draft 1'), 'draft 2'), 'draft 3');

    final undone = undo(written);
    expect(undone.present, 'draft 2');
    expect(canRedo(undone), isTrue);

    expect(redo(undone), written);
  });

  test('a history with nothing to undo comes back unchanged', () {
    final history = start(1);

    expect(undo(history), history);
    expect(redo(history), history);
  });

  test('a saved history can be put together again from its parts', () {
    // The package exports ValueSeq, so this needs no other import.
    final restored = History(ValueSeq(['draft 1']), 'draft 2', .empty());

    expect(restored, record(start('draft 1'), 'draft 2'));
    expect(undo(restored).present, 'draft 1');
  });

  test('two histories with the same contents are equal', () {
    expect(record(start('a'), 'b'), record(start('a'), 'b'));
    expect(record(start('a'), 'b').hashCode, record(start('a'), 'b').hashCode);
  });
}
