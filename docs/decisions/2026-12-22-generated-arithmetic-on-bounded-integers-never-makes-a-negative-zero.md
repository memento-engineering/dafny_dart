---
status: accepted
date: 2026-12-22
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "generated-arithmetic-on-bounded-integers-never-makes-a-negative-zero"
  surfaces:
    - "translator/src/Emit/ExpressionEmitter.Integers.cs"
    - "packages/dafny_values/lib/src/euclidean.dart"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by:
    - a-bounded-newtype-constructor-rejects-nan-and-normalises-negative-zero
  bead: "dfd-7lp"
  legacy-id: null
---

# Generated arithmetic on bounded integers never makes a negative zero

## Context and Problem Statement

Compiled to JavaScript, a Dart `int` is a double, so `-a` for a zero `a` and `0 * -5` are `-0.0`. It
equals `0`, so Dafny code cannot tell, but it prints as `-0.0` and `compareTo` puts it below `0`.
The integers ruling (`dafny_dart#bounded-newtypes-are-dart-int-and-plain-int-and-nat-are-bigint`)
does not cover this. This was an agent seat's own call, made while building the translator; nico has
not ruled on it.

## Considered Options

* Adding `0` to the result.
* A getter in the runtime package for products, and `0 - a` for negation.

## Decision Outcome

**Arithmetic on bounded integers in generated code never makes a negative zero: a product that can
be one goes through `withoutNegativeZero`, and a negation is written `0 - a`.**

1. **A product needs no getter** when the range of its newtype has no negative value, or one factor
   is a positive literal.

Adding `0` is rejected because the compiler to JavaScript removes it.

### Consequences

* Good, because a computed value prints and sorts the same on the VM and on the web.
* Bad, because generated arithmetic carries a call that a Dart reader has to have explained.
* Bad, because the translator has to track which expressions can be a negative zero, and every new
  arithmetic form has to be considered.
* Bad, because the rule covers only what generated code computes. On the web, a `-0.0` that
  hand-written Dart passes to a newtype's public constructor passes the range check unchanged.

### Confirmation

The golden case `negative_zero` pins the emitted forms.
