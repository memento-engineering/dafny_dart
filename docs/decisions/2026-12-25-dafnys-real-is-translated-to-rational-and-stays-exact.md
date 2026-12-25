---
status: accepted
date: 2026-12-25
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "dafnys-real-is-translated-to-rational-and-stays-exact"
  surfaces:
    - "translator/src/Check/TypeChecker.cs"
    - "translator/src/Model/RuntimeExports.cs"
    - "translator/src/Emit/ExpressionEmitter.Reals.cs"
  obsoletes: []
  updates:
    - "the-library-exports-exactly-the-runtime-types-its-signatures-use"
  obsoleted-by: null
  updated-by:
    - the-option-code-points-makes-every-string-of-a-library-a-value-string
  bead: "dfd-itu"
  legacy-id: null
---

# Dafny's real is translated to Rational and stays exact

Without this entry: A later change could round inside generated code, refuse a real in a public signature as it refuses nat, or accept a real where Dart needs a constant.

## Context and Problem Statement

The runtime library has an exact fraction for Dafny's `real`
(`dafny_dart#dafnys-real-is-an-exact-fraction-named-rational-in-dafny-values`), and the translator
still refused the type. A spec that measures anything had to scale its numbers to integers by hand.
The owner asked for the type to be translated. Where a real may stand, and what stays refused, is an
agent seat's own call.

`dafny_dart#the-library-exports-exactly-the-runtime-types-its-signatures-use` rules which runtime
types a library exports, and it names the three collections only.

## Considered Options

* Translate a real to the exact fraction, and round nowhere.
* Translate a real to a `double`, or let an author choose one.
* Accept a real only inside a library, as `nat` is accepted.

## Decision Outcome

**A Dafny `real` is translated to the exact fraction of the runtime library, and nothing in generated
code rounds.**

1. **A caller rounds, at the boundary.** Hand-written Dart converts a double on the way in and rounds
   once on the way out. A rounding inside generated code would compute what the proof did not cover.
2. **A real may stand wherever a type may,** a parameter of a public function included. Every fraction
   that a Dart caller can build is a real number, so a caller cannot break the proof with one. That is
   the difference from `nat`, which a negative integer would break.
3. **The rule on what a library exports stands.** The runtime types it covers are
   now `ValueMap`, `ValueSeq`, `ValueSet` and `Rational`.
4. **A newtype over real stays refused,** because a bounded newtype exists to give a native integer
   (`dafny_dart#bounded-newtypes-are-dart-int-and-plain-int-and-nat-are-bigint`).
5. **A real default and a real literal pattern are refused,** because neither is a Dart constant.
6. **An accumulator whose result is a real stays recursive** until a use asks for the loop.

### Consequences

* Good, because a spec can state a rule over rates and measurements as they are, and what Dafny
  proves about them holds for the Dart.
* Good, because the register still holds one list of the runtime types a library exports.
* Bad, because the fractions can grow with every operation, and a long computation gets slower.
* Bad, because a sum over a long sequence of reals can overflow the stack. Its doc comment says so.

### Confirmation

The golden case `reals`, the refusal cases whose names start with `refuse_real_`, and
`translator/test/test/reals_test.dart`, on the VM and on node.

Falsified by: a use where the growth of the fractions is too slow to accept, or a Dafny pin with a
floating-point type.
