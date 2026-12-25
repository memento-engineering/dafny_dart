---
status: accepted
date: 2026-12-25
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "a-loop-that-walks-a-sequence-from-its-front-is-a-for-in-loop"
  surfaces:
    - "translator/src/Model/Loop.cs"
    - "translator/src/Emit/FunctionEmitter.cs"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by: []
  bead: "dfd-oqa"
  legacy-id: null
---

# A loop that walks a sequence from its front is a for-in loop

Without this entry: A later change could name the loop variable after its parameter, refuse a function because that name is taken, or judge what Dart learns about the variable by rules of its own.

## Context and Problem Statement

`dafny_dart#the-translator-loops-only-what-dafny-classifies-as-tail-recursive` settles which
functions become loops, and not how a loop is written. Every loop tested its sequence for emptiness,
read the first element and assigned the rest of the sequence to the parameter. A Dart author writes
a for-in loop for that, and the output is reviewed like written code.

## Considered Options

* A for-in loop whose variable gets its name from the parameter, such as `value` for `values`.
* A for-in loop with one fixed name, and a refusal where that name is taken.
* A for-in loop with one fixed name, and the while form where that name is taken.
* For what Dart learns about the loop variable: a syntactic test of its own, or the rules that
  already hold for every other variable.

## Decision Outcome

**A loop that walks a sequence from its front is written as a for-in loop over it, wherever that is
correct Dart that the analyzer accepts.**

1. **What a walk is.** A loop that does nothing with a sequence parameter but read its first element
   and pass on the rest is written as a for-in loop over that parameter. Every other loop keeps the
   while form.
2. **Only compiled code decides.** What the proof alone reads has no effect on the form.
3. **The loop variable has one fixed name.** It is not made from the name of the parameter, because
   that would be a guess at English.
4. **A clash changes the form and refuses nothing.** Where the fixed name is taken, or where Dart
   would learn from a variable what it does not learn from an element and report dead code, the loop
   keeps the while form. It is not refused, because the while form is still correct Dart.
5. **One set of rules for what Dart learns.** What Dart learns about the loop variable is judged by
   the same rules that the translator uses for every other variable, never by a second set.

A name made from the parameter is rejected because English plurals follow no fixed rule. A refusal on
a clash is rejected because it would take away Dafny that translates correctly. A separate syntactic
test for what Dart learns is rejected because it would drift from the first.

A for-in loop whose result differs from the while form falsifies this decision. So does a walk that
the analyzer reports.

### Consequences

* Good, because a reader sees the loop that a Dart author would write.
* Bad, because a small change in the Dafny, such as a variable with the fixed name, changes the form
  of the Dart.

### Confirmation

The golden cases `loops_for_in` and `loops_for_in_name` hold both forms. `docs/subset.md` holds the
exact conditions.
