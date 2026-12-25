---
status: accepted
date: 2026-12-25
decision-makers:
  - "nico"
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "a-datatype-marked-dart-nullable-has-two-members-for-nullable-dart-values"
  surfaces:
    - "translator/src/Check/AttributeRules.cs"
    - "translator/src/Check/ProofChecker.cs"
    - "translator/src/Check/NameChecker.cs"
    - "translator/src/Emit/DatatypeEmitter.cs"
  obsoletes: []
  updates:
    - "a-program-whose-proof-has-a-known-hole-is-refused"
    - "a-function-declared-in-a-datatype-becomes-a-method-of-its-dart-class"
  obsoleted-by: null
  updated-by: []
  bead: "dfd-gus"
  legacy-id: null
---

# A datatype marked dart_nullable has two members for nullable Dart values

Without this entry: A later change could write an option as a nullable type, give the conversions to a datatype whose author did not ask for them, or add another member that the Dafny does not declare, and callers would lose values or meet an API that nobody chose.

## Context and Problem Statement

An option written in Dafny is a sealed class in Dart. Hand-written Dart that meets it holds nullable
values, so every caller writes the same two conversions, one on the way in and one on the way out. A
review of a generated package named this. The author cannot write them in Dafny, which has no null for
these types.

Two entries stood in the way. `dafny_dart#a-program-whose-proof-has-a-known-hole-is-refused` accepts no
attribute that changes the Dart, and
`dafny_dart#a-function-declared-in-a-datatype-becomes-a-method-of-its-dart-class` allows no member that the
Dafny does not declare.

## Considered Options

* The author marks the datatype, and the translator writes its two conversions.
* The option becomes a nullable type in Dart.
* The translator recognises an option by its shape and writes the conversions without a mark.

## Decision Outcome

**An author can mark a datatype so that the translator writes its conversions from and to a nullable Dart
value, and the option itself never becomes a nullable type.** (nico's ruling, 2026-12-23.)

1. **The author's mark alone asks for the conversions.** A datatype is never recognised by its shape,
   because the translator does not guess what a datatype is for.
2. **The mark is accepted on a datatype only, and an attribute nobody has looked at is still refused.**
   This amends rule 3 of the entry on proofs. The mark opens no hole, because it adds no assumption and
   skips no obligation.
3. **The two conversions are the only members that the Dafny does not declare.** This amends the entry on
   methods. Any other undeclared member still falsifies that entry, a generated getter among them.
4. **A datatype that is only provided cannot be marked,** because the conversion would hand out the
   construction that the export set hides.
5. **Every name that would meet one of the two members is refused, and none is renamed.** That holds
   whether or not the datatype has methods, so that adding a method never makes an accepted name a refused
   one.
6. **Generated code never calls the conversions.** They are for Dart callers only.

A nullable type is rejected because an option of an option would then lose a value: a present nothing and
nothing would both be null. Recognition by shape is rejected because two constructors with one field
between them can mean something other than a value that may be missing.

The names of the mark and of the two members, the shape that can be marked and the messages are in
`docs/subset.md`.

### Consequences

* Good, because a caller converts in one expression, and the two directions are written and tested once.
* Good, because the Dafny source shows which datatypes have the conversions.
* Bad, because a caller who chooses a nullable type argument loses the difference between a present null
  and nothing.
* Bad, because marking a datatype can turn a name that was accepted, also one elsewhere in the library,
  into a refusal.
* Bad, because the conversions of a private datatype are written although nobody can call them, and the
  analyzer reports one of them.

### Confirmation

The golden case `datatype_nullable` pins the two members, and the cases whose names start with
`refuse_dart_nullable` pin rules 2, 4 and 5. `translator/test/test/datatype_nullable_test.dart` converts
both ways, also for an option of an option.

Falsified by: a conversion on a datatype that its author did not mark, a member besides these two that the
Dafny does not declare, or a signature in generated Dart that writes an option as a nullable type.
