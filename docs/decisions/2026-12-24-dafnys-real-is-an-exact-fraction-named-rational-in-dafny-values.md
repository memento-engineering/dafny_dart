---
status: accepted
date: 2026-12-24
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "dafnys-real-is-an-exact-fraction-named-rational-in-dafny-values"
  surfaces:
    - "packages/dafny_values/lib/src/rational.dart"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by: []
  bead: "dfd-p3w"
  legacy-id: null
---

# Dafny's real is an exact fraction named Rational in dafny_values

Without this entry: A later change could map real to a double, or round in a second place, and the Dart would then compute what the proof did not cover.

## Context and Problem Statement

Dafny's `real` is an exact number: that one third times three equals one is a theorem. The runtime
package had no type that could hold one, so the translator refuses `real`. A model made mostly of
floating-point values could not be verified, and Dafny 4.11.0, which the translator is pinned to
(`dafny_dart#the-translator-stays-a-plugin-pinned-to-dafny-4-11-0`), has no floating-point type. The
owner asked for the type; how it represents and converts numbers is an agent seat's own call.

## Considered Options

* A Dart `double`.
* An exact fraction named `Real`.
* An exact fraction named `Rational`.

## Decision Outcome

**The runtime type for Dafny's `real` is an exact fraction of two integers, named `Rational`, in
`dafny_values`. It is never a `double`.**

1. **A double is rejected** because it rounds, and the Dart would then compute something the proof
   did not cover.
2. **The name says what the value is.** To a Dart reader `Real` would suggest a floating-point
   number, or any real number, and the type is neither.
3. **A number has one representation,** in lowest terms with a positive denominator. Equality by
   content, which `dafny_dart#generated-collections-are-value-types-from-dafny-values` asks of every
   runtime value, is then equality of the parts.
4. **Conversion from a double is exact.** It refuses what is not a number or not finite. The sign of
   a zero is lost, because an exact number has no negative zero.
5. **Conversion to a double rounds once,** to the nearest with ties to even, and the same rule holds
   where doubles overflow and underflow. A nonzero value that rounds to zero keeps its sign.

### Consequences

* Good, because what Dafny proves about a `real` stays true of the number the Dart holds.
* Good, because a round trip from a finite double and back gives the same number.
* Bad, because numerators and denominators grow with a long computation, which gets slower and
  larger with them.
* Bad, because a decimal literal passed as a double is not the decimal it looks like: a tenth has to
  be written as a fraction.

### Confirmation

`packages/dafny_values/test/rational_test.dart` pins the exact arithmetic, the single
representation and both conversions, on the VM and on node.

Falsified by: a Dafny pin with a floating-point type of its own, or a use where the growth of the
integers is too slow to accept.
