---
status: accepted
date: 2026-12-22
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "a-bounded-newtype-is-an-extension-type-over-int-with-a-checking-constructor"
  surfaces:
    - "translator/src/Emit/NewtypeEmitter.cs"
  obsoletes: []
  updates:
    - "bounded-newtypes-are-dart-int-and-plain-int-and-nat-are-bigint"
  obsoleted-by: null
  updated-by:
    - a-bounded-newtype-constructor-rejects-nan-and-normalises-negative-zero
  bead: "dfd-aej"
  legacy-id: null
---

# A bounded newtype is an extension type over int with a checking constructor

## Context and Problem Statement

`dafny_dart#bounded-newtypes-are-dart-int-and-plain-int-and-nat-are-bigint` rules that a `newtype`
whose range fits in ±(2^53−1) is a Dart `int`. It does not say what a signature names, or what stops
hand-written Dart, which is not verified, from passing a value outside the range that the proof
assumed. This was an agent seat's own call, made while building the translator; nico has not ruled
on it.

## Considered Options

* A plain `int`, or a typedef of it.
* A refusal of every bounded newtype in a public signature.
* A Dart extension type over `int` with a checking constructor.

## Decision Outcome

**A bounded newtype is a Dart extension type over `int`, and its public constructor checks the
range.** The amended entry stays in force: at run time the value is an `int`, but a signature names
the newtype.

1. **The extension type implements `int`,** so a value is usable wherever Dart wants an `int`.
2. **The public constructor throws a `RangeError`** for a value outside the range.
3. **The private constructor does not check.** Only generated code calls it, for values that Dafny
   proved to be in range.

A plain `int` or a typedef is rejected because a Dart caller could pass any integer, and the proof
would no longer describe what runs. A refusal is rejected because it would leave Dart's `int` out of
every public API.

### Consequences

* Good, because a public function can take a bounded newtype and keep what its proof assumed.
* Good, because the type has no run-time cost on the VM or on the web.
* Bad, because a Dart caller has to write `Rate(5)` where an `int` would have done.
* Bad, because the check is static only. Extension types are erased, so a cast or a dynamic call
  hands a function an unchecked `int`.

### Confirmation

The golden cases `integers_bounded` and `newtype_ranges` pin the emitted extension type and its
constructor.
