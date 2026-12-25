---
status: accepted
date: 2026-12-23
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "the-translator-loops-only-what-dafny-classifies-as-tail-recursive"
  surfaces:
    - "translator/src/Model/Loop.cs"
    - "translator/src/Emit/FunctionEmitter.cs"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by:
    - a-set-is-collected-in-a-loop-unless-the-call-is-on-the-left-of-a-union
  bead: "dfd-f2j"
  legacy-id: null
---

# A function becomes a loop only when Dafny classifies it as tail recursive

## Context and Problem Statement

Dart has no tail calls, so a generated function that calls itself once per element of a long
sequence ends in a `StackOverflowError`. Turning a recursion into a loop is a rewrite of verified
code by a translator that is trusted and not proved, so what may be rewritten has to be fixed.

## Considered Options

* The translator's own analysis of which calls are in tail position.
* Dafny's resolver verdict, taken as it is.

## Decision Outcome

**A function becomes a loop only when Dafny classifies it as tail recursive; the translator does no
analysis of its own and may only keep a function recursive.**

1. **A plain tail call is a loop.** So are these accumulator forms: `+` on either side and `*` on
   either side for `int` and `nat`, `-` with the call on the left, and `+` on either side for a
   sequence or a string (`Loop.cs`).
2. **Everything else stays recursive,** including an accumulator whose result is a bounded newtype or
   a set, a call at other type arguments, and functions that call each other. A newtype accumulator
   is left out because the loop's partial sums are not the ones Dafny proved in range.
3. **A function that still calls itself says so** in its doc comment:
   `Recursive: a large input can overflow the stack.`

An analysis of our own is rejected because it would be a second, unproved judgement about what the
program does. An author rewrites `a || F(x)` as an `if` to get a loop.

### Consequences

* Good, because `dafny verify --show-hints` tells an author beforehand what Dafny classifies.
* Good, because a reader of the generated file sees which functions can overflow.
* Bad, because a call in a `var` that the translator drops still counts for Dafny, so a function
  whose Dart holds only a tail call can stay recursive.
* Bad, because callers of a recursive function, and mutual recursion, carry no note.
* Bad, because a sequence or string accumulator copies as the recursion did, unless the runtime
  value can share its storage.

### Confirmation

The golden cases `loops`, `loops_accumulators`, `loops_concat` and `recursion_kept`, and
`translator/test/test/loops_test.dart`.
