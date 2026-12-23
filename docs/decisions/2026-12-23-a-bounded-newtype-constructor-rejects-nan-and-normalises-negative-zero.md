---
status: accepted
date: 2026-12-23
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "a-bounded-newtype-constructor-rejects-nan-and-normalises-negative-zero"
  surfaces:
    - "translator/src/Emit/NewtypeEmitter.cs"
  obsoletes: []
  updates:
    - "a-bounded-newtype-is-an-extension-type-over-int-with-a-checking-constructor"
    - "generated-arithmetic-on-bounded-integers-never-makes-a-negative-zero"
  obsoleted-by: null
  updated-by: []
  bead: "dfd-cjm"
  legacy-id: null
---

# A bounded newtype's constructor rejects NaN and normalises negative zero

## Context and Problem Statement

Two holes were left in the public constructor of a bounded newtype
(`dafny_dart#a-bounded-newtype-is-an-extension-type-over-int-with-a-checking-constructor`). Compiled
to JavaScript, a Dart `int` can be NaN, and every comparison with NaN is false, so a check that asks
whether a value is out of range lets it through; a verified, terminating function then never
returned. And `-0.0` is inside any range that holds zero, so hand-written Dart could pass it in,
which `dafny_dart#generated-arithmetic-on-bounded-integers-never-makes-a-negative-zero` records as
not covered.

## Decision Outcome

**The public constructor of a bounded newtype accepts a value only when it is shown to be in range,
and returns a plain zero for JavaScript's negative zero.**

1. **The check states what is in range** (`value >= low && value <= high`) and throws a `RangeError`
   for the rest, NaN included. `RangeError.checkValueInInterval` is not used.
2. **A range that holds zero** passes the value through `withoutNegativeZero` (`NewtypeEmitter`).

Both amended entries stay in force. This one extends the second from computed values to values that
enter through the constructor.

### Consequences

* Good, because a value made by the constructor keeps what the proof assumed, on the VM and the web.
* Bad, because a file with such a newtype imports `dafny_values` for one getter.
* Bad, because a cast or a dynamic call still passes an unchecked `int`, NaN and `-0.0` included.

### Confirmation

The golden cases `newtype_ranges` and `negative_zero` pin the constructor, and
`translator/test/test/integers_test.dart` runs it.
