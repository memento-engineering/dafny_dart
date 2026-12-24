---
status: accepted
date: 2026-12-22
decision-makers:
  - "nico"
consulted:
  - "claude"
informed: []
register:
  spec: 1
  slug: "bounded-newtypes-are-dart-int-and-plain-int-and-nat-are-bigint"
  surfaces:
    - "translator/src/**"
    - "translator/test/cases/**"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by:
    - a-bounded-newtype-is-an-extension-type-over-int-with-a-checking-constructor
    - a-library-can-be-translated-with-strings-as-unicode-scalar-values
  bead: "dfd-8uk"
  legacy-id: null
---

# Bounded newtypes are Dart int, plain int and nat are BigInt, and strings support only equality

## Context and Problem Statement

Dafny's `int` and `nat` are unbounded, and that includes the length of a sequence. Dart's `int` is
exact only within ±(2^53−1) on the web. Dafny strings are sequences of Unicode scalar values, and
Dart strings count UTF-16 code units. The first proposal was to translate only integer types proven
to fit 53 bits and refuse the rest; nico asked for both `int` and `BigInt`.

## Considered Options

* A Dart `int` for bounded types and a refusal for plain `int`.
* A Dart `int` for bounded types and `BigInt` for plain `int` and `nat`.

## Decision Outcome

**A `newtype` whose range fits in ±(2^53−1) is a Dart `int`, and plain `int` and `nat` are
`BigInt`.** (nico's ruling, 2026-12-22.)

1. **A length compared with a small literal or with another length** is emitted as a plain length
   comparison in Dart, with no `BigInt`.
2. **String length and indexing are refused,** because the two languages count different units.
3. **String equality is allowed.**

Refusing plain `int` is rejected because ordinary Dafny, lengths included, would not translate.

### Consequences

* Good, because both representations are exact, on the web as elsewhere.
* Good, because a spec author chooses a Dart `int` by declaring a bounded `newtype`.
* Bad, because a `BigInt` surfaces in generated signatures wherever a spec says `int` or `nat`, and
  it is slower and more awkward for a Dart caller.
* Bad, because a spec that needs to measure or slice a string cannot be translated.
