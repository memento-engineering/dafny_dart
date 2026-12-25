# Writing a verified package

This guide builds a small proven package from nothing: an undo history. You write it in Dafny,
Dafny proves undo and redo reverse each other, and the translator writes the Dart your app calls.

The finished package is in [`examples/histories`](../examples/histories). Every command and
every output on this page comes from it.

```mermaid
flowchart LR
    a[1. Write the code<br/>in Dafny] --> b[2. State the rules] --> c[3. Prove] --> d[4. Translate] --> e[5. Package] --> f[6. Call it<br/>from Dart]
```

## Before you start

Check that the logic is worth proving. [When to verify](when-to-use.md) has the test: can you
state a rule for every input, more simply than the code?

An undo history passes. The rule is one sentence: *undo, then redo, gives back the same history,
and nothing is ever lost.* The code that makes it true moves values between three places, and an
off-by-one or a reversed list breaks it without a crash.

You also need **Dart 3.13 or later** (Flutter 3.47 or later) for your package and for any app
that uses it, because the generated code uses current language features.

Then set up the toolchain once. It goes into `.tools/` inside the checkout, with its own Dart for
the translator:

```sh
tool/bootstrap.sh   # Dafny 4.11.0, the .NET 8 SDK and a Dart SDK
tool/build.sh       # the translator
```

## 1. Write the code in Dafny

A history is three parts: what came before, the current value, and what was undone.

| After | `past` | `present` | `future` |
|---|---|---|---|
| `Start(a)` | | `a` | |
| `Record(b)` | `a` | `b` | |
| `Record(c)` | `a` `b` | `c` | |
| `Undo` | `a` | `b` | `c` |
| `Undo` | | `a` | `b` `c` |
| `Redo` | `a` | `b` | `c` |
| `Record(d)` | `a` `b` | `d` | |

Undo moves the current value to the front of `future` and takes the last of `past`. Redo does the
opposite. Recording a new value clears `future`.

In Dafny, the history is a `datatype` and each operation is a `function`. Put this in
`spec/histories.dfy`:

```dafny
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
}
```

Three habits here matter for the Dart that comes out.

- **Every function answers for every input.** `Undo` on a history with nothing to undo returns it
  unchanged. It does not demand `CanUndo` with a `requires` clause, because the translator refuses
  a precondition on a function Dart can call: your Dart callers are not proven.
- **Doc comments are written for the Dart reader.** They are carried over as `///` comments.
- **Only what [the subset](subset.md) allows.** Datatypes, functions, sequences, comparisons.

Dafny is already checking more than a Dart compiler would. `history.past[|history.past| - 1]`
is accepted only because the `if` above it shows the sequence is not empty. Delete the `if` and
Dafny rejects the function, because nothing shows that the sequence has a last element. No test
has been written yet.

## 2. State the rules

A rule is a `lemma`: a claim Dafny must prove for every input. Add these inside the module.

```dafny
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
```

Read `RedoReversesUndo` aloud: for every history that can be undone, redoing the undo gives the
history back. `T` is any type, and `history` is any history at all: of any length, with any
contents.

This is the part a person must read and agree with. Notice that it says nothing about how `Undo`
works. Someone who has never seen the code can check that these claims are what an undo history
should promise.

The last four were easy to leave out. Without them, a `CanUndo` that always answered `false`
would still have passed the first four: they only say what happens when it is true. State what
each function your app calls must do, not only the headline rule.

The bodies are empty because Dafny finds these proofs by itself. Harder rules need help: a body
that walks Dafny through the argument, usually by induction.

A `ghost function` such as `Everything` exists only to state rules. It never becomes Dart.

## 3. Prove

Translating proves first, so you can go straight to step 4. To check proofs alone while you work,
run Dafny directly (from bash):

```sh
. tool/env.sh
dafny verify spec/histories.dfy
```

```
Dafny program verifier finished with 10 verified, 0 errors
```

Now see what a proof is worth. Make the mistake this code invites: in `Undo`, put the current
value at the wrong end of `future`.

```diff
-        [history.present] + history.future)
+        history.future + [history.present])
```

Every history with at most one undone change still behaves correctly. A test that undoes once
and redoes once passes. Dafny does not:

```
histories.dfy(65,32): Related location: this is the postcondition that could not be proved
   |
65 |     ensures Redo(Undo(history)) == history
   |                                 ^^

Dafny program verifier finished with 7 verified, 3 errors
```

Three of the rules fail, and no Dart is written. Put the line back.

## 4. Translate

```sh
tool/translate.sh spec/histories.dfy lib/src/histories.g
```

This proves the file again and writes `lib/src/histories.g.dart`:

```dart
/// What came before, the current value, and what was undone.
/// [past] is oldest first. [future] has the next value to redo first.
final class const History<T>(
  final ValueSeq<T> past,
  final T present,
  final ValueSeq<T> future,
) {
  // ==, hashCode and toString follow, comparing by content.
}

/// Makes [value] current. Anything undone before this can no longer be redone.
History<T> record<T>(History<T> history, T value) =>
    History<T>(history.past + ValueSeq<T>([history.present]), value, .empty());

/// Whether there is a change to undo.
bool canUndo<T>(History<T> history) => history.past.isNotEmpty;

/// Steps back once. A history with nothing to undo comes back unchanged.
History<T> undo<T>(History<T> history) => history.past.isEmpty
    ? history
    : History<T>(
        history.past.sublist(0, history.past.length - 1),
        history.past[history.past.length - 1],
        ValueSeq<T>([history.present]) + history.future,
      );
```

What changed on the way:

- The datatype is an immutable class with `==` and `hashCode` by content. Its fields are declared
  in the class header, and `.empty()` is Dart's short form of `ValueSeq<T>.empty()`.
- `seq<T>` is `ValueSeq<T>`, from the `dafny_values` package. A Dart `List` compares by identity,
  and the proof relies on comparing by content.
- Names follow Dart's conventions: `Undo` is `undo`.
- The eight lemmas and `Everything` are gone. They were for the proof.

**When the package works on text.** A Dafny `string` is a Dart `String`, which is right for a package
that only compares and joins strings. A package that has to look at characters needs strings that
count as Dafny does. Pass `--code-points` for one:

```sh
tool/translate.sh spec/my_rules.dfy lib/src/my_rules.g --code-points
```

Every string of the library is then a `ValueString`, a string of Unicode scalar values, and the header
of the file says `// Strings: code points`. Length, indexing, slices and characters are then compiled;
[Strings](subset.md#with---code-points) says how. A `char` is a Dart `int`, and a public function takes
a string and never a `char`. The option costs your callers something: they pass `ValueString(text)`, which throws a `FormatException` on a lone surrogate, and
call `toString()` on what comes back. A string can then be neither a `match` pattern nor a default
value. The Dafny does not show the choice, so whatever regenerates the file, your CI included, must
pass the same option.

If the translator refuses something, it says what and where. Rewrite that part inside
[the subset](subset.md), or leave it in hand-written Dart.

## 5. Package

A verified package is an ordinary Dart package with the Dafny beside the Dart.

```
histories/
  pubspec.yaml
  README.md                what the package does and what is proved
  CHANGELOG.md
  spec/
    histories.dfy          the source: code, rules and proofs
  lib/
    histories.dart         exports the generated library
    src/
      histories.g.dart     generated; never edited by hand
  example/
    histories_example.dart a program that uses it
  test/
    histories_test.dart    a few examples
```

Say in the README what is proved, in words a caller can check against the spec, and what is not:
the translator and the runtime library are trusted.

The package needs Dart 3.13 or later and depends on `dafny_values` and nothing else:

```yaml
environment:
  sdk: ^3.13.0

dependencies:
  dafny_values:
    path: ../../packages/dafny_values
```

Add a skill, so that the coding agents of people who use the package call it correctly. It
lives in `skills/histories-undo-history/SKILL.md` and lists the API and the proven rules.
[Teaching your agent](agents.md) explains how it reaches them.

Commit the generated file with its source. To change the package, change the Dafny and translate
again. CI does the same and fails if the committed Dart differs from what the Dafny produces.

## 6. Call it from Dart

An app depends on the package and calls plain functions. It needs no Dafny and no .NET.

```dart
import 'package:histories/histories.dart';

void main() {
  var history = start('draft 1');
  history = record(history, 'draft 2');
  history = record(history, 'draft 3');

  history = undo(history);
  print(history.present);     // draft 2
  print(canRedo(history));    // true

  history = redo(history);
  print(history.present);     // draft 3
  print(history.past.toList()); // [draft 1, draft 2]
}
```

`History` works for any value type, with one condition: the values must compare by content.
Strings, numbers, enums, records and generated classes do. A Dart `List` does not, so wrap it in a
`ValueSeq` first. [What a Dart caller must know](subset.md#what-a-dart-caller-must-know) has the
full list.

## In your own repository

The example above lives in this repository. Your spec belongs in yours, beside the Dart that is
generated from it, in the repository that owns the rule. Give the two a package of their own, as
in step 5, and let the code that uses them depend on it. The tests, coverage and mutation runs of
your hand-written packages then leave the generated code out, and it needs none of them: it is
proved.

Three things keep the spec, the generated Dart and the translator together:

- **Pin one commit of `dafny_dart`.** Depend on the runtime library at that commit, and translate
  with a checkout of the same commit, so the generated code and the library it imports match.

  ```yaml
  dependencies:
    dafny_values:
      git:
        url: https://github.com/memento-engineering/dafny_dart.git
        path: packages/dafny_values
        ref: <commit>
  ```

- **Commit the generated file with the spec.** A reviewer then sees both the rule and the Dart
  that ships.
- **Regenerate in CI and fail on a difference.** Your tests cannot tell that a generated file is
  stale, because they do not run Dafny. A CI job can: it checks out `dafny_dart` at the pinned
  commit, runs `tool/bootstrap.sh`, `tool/build.sh` and `tool/translate.sh` on your spec, then
  `git diff --exit-code`.

The [`decisions`](https://github.com/memento-engineering/decisions) repository is set up this
way. Its
[script](https://github.com/memento-engineering/decisions/blob/main/tool/generate_graph.sh) fetches the pinned translator and regenerates, and
the `verified_graph` job in [its CI](https://github.com/memento-engineering/decisions/blob/main/.github/workflows/ci.yaml) runs that script.
[The case study](case-study-decisions-graph.md) tells how that went.

## What is left to test

Dafny proved the rules for every history, so no test needs to check them. The package keeps
[a few examples](../examples/histories/test/histories_test.dart) that show how the API is called
and would catch a package that is wired up wrong.

In the app, test what the proof does not reach: the code that decides when to record, and the
screen that shows the result.
