/** An undo history for any kind of value. */
module Histories {
  /**
   * What came before, the current value, and what was undone.
   * [past] is oldest first. [future] has the next value to redo first.
   */
  datatype History<T> = History(past: seq<T>, present: T, future: seq<T>)

  /** A history that holds only [value]. */
  function Start<T>(value: T): History<T> {
    History([], value, [])
  }

  /** Makes [value] current. Anything undone before this can no longer be redone. */
  function Record<T>(history: History<T>, value: T): History<T> {
    History(history.past + [history.present], value, [])
  }

  /** Whether there is a change to undo. */
  predicate CanUndo<T>(history: History<T>) {
    |history.past| > 0
  }

  /** Whether there is a change to redo. */
  predicate CanRedo<T>(history: History<T>) {
    |history.future| > 0
  }

  /** Steps back once. A history with nothing to undo comes back unchanged. */
  function Undo<T>(history: History<T>): History<T> {
    if |history.past| == 0 then
      history
    else
      History(
        history.past[..|history.past| - 1],
        history.past[|history.past| - 1],
        [history.present] + history.future)
  }

  /** Steps forward once. A history with nothing to redo comes back unchanged. */
  function Redo<T>(history: History<T>): History<T> {
    if |history.future| == 0 then
      history
    else
      History(
        history.past + [history.present],
        history.future[0],
        history.future[1..])
  }

  // Everything below is for the proof. None of it becomes Dart.

  /** Every value the history holds, oldest first. */
  ghost function Everything<T>(history: History<T>): seq<T> {
    history.past + [history.present] + history.future
  }

  lemma UndoReversesRecord<T>(history: History<T>, value: T)
    ensures Undo(Record(history, value)).present == history.present
    ensures Undo(Record(history, value)).past == history.past
  {}

  lemma RedoReversesUndo<T>(history: History<T>)
    requires CanUndo(history)
    ensures Redo(Undo(history)) == history
  {}

  lemma UndoReversesRedo<T>(history: History<T>)
    requires CanRedo(history)
    ensures Undo(Redo(history)) == history
  {}

  lemma UndoAndRedoLoseNothing<T>(history: History<T>)
    ensures Everything(Undo(history)) == Everything(history)
    ensures Everything(Redo(history)) == Everything(history)
  {}

  /** A new history has one value, with nothing to undo or redo. */
  lemma StartHoldsOnlyItsValue<T>(value: T)
    ensures Start(value).present == value
    ensures Everything(Start(value)) == [value]
    ensures !CanUndo(Start(value)) && !CanRedo(Start(value))
  {}

  /** A recorded value is current, can be undone, and leaves nothing to redo. */
  lemma RecordMakesCurrent<T>(history: History<T>, value: T)
    ensures Record(history, value).present == value
    ensures CanUndo(Record(history, value)) && !CanRedo(Record(history, value))
  {}

  /** [CanUndo] holds exactly when [Undo] would change the history. */
  lemma CanUndoIffUndoChanges<T>(history: History<T>)
    ensures CanUndo(history) <==> Undo(history) != history
  {}

  /** [CanRedo] holds exactly when [Redo] would change the history. */
  lemma CanRedoIffRedoChanges<T>(history: History<T>)
    ensures CanRedo(history) <==> Redo(history) != history
  {}
}
