---
status: accepted
date: 2026-12-23
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "generated-dart-uses-primary-constructors-and-two-dot-shorthands"
  surfaces:
    - "translator/src/Emit/DatatypeEmitter.cs"
    - "translator/src/Emit/ExpressionEmitter.cs"
    - "translator/src/Emit/ExpressionEmitter.Collections.cs"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by: []
  bead: "dfd-o6x"
  legacy-id: null
---

# Generated Dart uses primary constructors, and dot shorthands for enum values and empty collections only

## Context and Problem Statement

`dafny_dart#the-repository-pins-dart-3-14-5-and-generated-packages-require-dart-3-13` lets generated
code use what Dart 3.13 added. It does not say which of those features the translator writes. A dot
shorthand is legal in far more places than a reader can follow, and Dart takes its meaning from a
context type that the translator did not necessarily write.

## Considered Options

* Shorthands wherever Dart resolves them, including `BigInt` constants, constructor calls and newtype
  literals.
* Shorthands for enum values and empty collections only, in a fixed list of places.

## Decision Outcome

**Generated Dart writes datatype classes with primary constructors, and uses a dot shorthand only for
an enum value (`.red`) and for an empty sequence, set or map (`.empty()`).**

1. **Fields are declaring parameters** of the class header and carry their doc comments there
   (`DatatypeEmitter`).
2. **A shorthand stands only in a place listed under "Dot shorthands" in `docs/subset.md`,** where
   the type comes from a declaration the translator wrote or from the value beside it.
3. **Everything else is written in full,** including `BigInt.zero`, a newtype literal and the new
   values of a tail call.

The wider use is rejected because outside these two cases the type name tells the reader something
that is not otherwise on the line.

### Consequences

* Good, because a datatype reads as one header instead of fields and a constructor that repeats them.
* Good, because a short value cannot come to mean something else.
* Bad, because a primary constructor carries no doc comment, so generated code is not clean under
  `public_member_api_docs`.
* Bad, because the list of places is something every new expression form has to be checked against.

### Confirmation

The golden cases `shorthands`, `shorthands_nested` and `datatype_record` pin the emitted forms.
