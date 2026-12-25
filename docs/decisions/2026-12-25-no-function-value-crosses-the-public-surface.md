---
status: accepted
date: 2026-12-25
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "no-function-value-crosses-the-public-surface"
  surfaces:
    - "translator/src/Check/TypeChecker.cs"
    - "translator/src/Check/SubsetChecker.cs"
    - "translator/src/Check/ExpressionChecker.cs"
    - "translator/src/Model/Loop.cs"
    - "translator/src/Emit/BlockEmitter.cs"
    - "translator/src/Emit/ExpressionEmitter.Functions.cs"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by: []
  bead: "dfd-vvk"
  legacy-id: null
---

# No function value crosses the public surface

Without this entry: A later change could let Dart pass a closure into proved code or call a returned function without a proof, keep a function where it is compared by content, or loop a function whose lambda then reads a later step.

## Context and Problem Statement

Every function value was refused, so an author had to write each loop over a sequence out as a recursive
function of its own. Compiling them raises three questions that a later change could answer differently:
whether a function may pass between the library and hand-written Dart, where one may be kept inside the
library, and what a loop does with a closure that outlives its step.

`dafny_dart#the-default-export-set-decides-what-dart-can-call-and-it-must-be-total` requires that what Dart
can call is total, and puts no condition of its own on result types. This entry leaves it as it is: the
refusal of a function in a result is one of the compiled subset of types.
`dafny_dart#the-translator-loops-only-what-dafny-classifies-as-tail-recursive` lets the translator keep a
function recursive that Dafny would allow to be a loop, and the third ruling uses that right.

## Considered Options

* Function values may cross the public surface where their type is total.
* No function value crosses the public surface.
* For a lambda that would see a parameter change: a copy of the variable for each step, or recursion.

## Decision Outcome

**No function value crosses the public surface, in either direction.**

1. **Neither in nor out.** A closure written in Dart is not verified: it can throw, not return, or answer
   differently for the same argument, and the proofs assume none of that. No proof covers a call from Dart
   of a function that the library returned. This includes a total function in a result, so that one rule
   holds for every function type.
2. **A function value stands only where nothing compares it by content.** Datatypes, tuples and
   collections are compared by content and a function has only identity, so none of them holds one. A type
   argument is no function type either, because generic code may keep its value in one of those.
3. **A function whose lambda would see a parameter change stays recursive.** A Dart closure captures the
   variable and not its value. The rule is judged on the Dafny and is the same for every form of loop. A
   function that calls itself inside a lambda stays recursive too, because that call is no step of a loop.
4. **The translator writes no wrapper of its own.** A function that needs a named argument is refused as a
   value, and the author writes the lambda in the Dafny.
5. **A lambda that a variable stands for is written as a local function**, as a Dart author writes it.

Total functions in a public result are rejected for now because an erased precondition, a natural number
or a character among the parameters of the returned function would go unchecked, and telling the safe ones
apart needs an analysis of its own. Allowing them is a widening, and needs a ruling of its own. A copy of the
variable for each step is rejected because the translator would have to invent a name, and the author gets the
same with a variable in the Dafny.

A generated public signature with a function type falsifies this decision. So does a loop whose lambda
reads the value of a later step.

### Consequences

* Good, because an erased precondition of a function value is safe: every call of one is in verified Dafny.
* Good, because a generic loop is written and proved once.
* Bad, because a Dart caller cannot pass a callback. It passes data, or a datatype that says which case is
  wanted.
* Bad, because a lambda that reads the walked sequence costs its function the loop until the author binds
  the element to a variable.

### Confirmation

The golden case `function_values` and the refusal cases beside it. `docs/subset.md` holds the exact places
and conditions under "Function values" and "What stays recursive".
