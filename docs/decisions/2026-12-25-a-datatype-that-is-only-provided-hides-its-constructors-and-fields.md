---
status: accepted
date: 2026-12-25
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "a-datatype-that-is-only-provided-hides-its-constructors-and-fields"
  surfaces:
    - "translator/src/Model/CompiledProgram.cs"
    - "translator/src/Model/DatatypeShape.cs"
    - "translator/src/Emit/DatatypeEmitter.cs"
  obsoletes: []
  updates:
    - "the-default-export-set-decides-what-dart-can-call-and-it-must-be-total"
  obsoleted-by: null
  updated-by: []
  bead: "dfd-zfy"
  legacy-id: null
---

# A datatype that is only provided hides its constructors and fields

Without this entry: A later change could show Dart callers a constructor or a field of a datatype that its module only provides, or write such a datatype as an enum, and a caller could then build a value that no lemma covers.

## Context and Problem Statement

`dafny_dart#the-default-export-set-decides-what-dart-can-call-and-it-must-be-total` makes public what
the default export set provides or reveals, and treats the two alike. So a Dart caller could build a
value of a datatype that a module only provides, and read its fields. No lemma about what the
library's functions return holds for such a value. In Dafny a module that imports a provided type can
do neither.

nico affirmed that entry in row 5 of `dafny_dart#docket-2026-12-22`, which is where the ruling is read,
although the body of the entry still says that he has not ruled on it. This entry amends an affirmed
rule. It does so on the instruction of bead dfd-zfy, and not as an agent's own call.

## Considered Options

* Hide the constructors and the fields of a datatype that is only provided.
* Hide the constructors only.
* Hide both, and keep a datatype whose constructors have no arguments an enum.
* Hide both, and leave the hidden fields out of what decides the export of runtime types.

## Decision Outcome

**A datatype that the default export set only provides is public by its name alone.**

1. **A Dart caller can neither build a value of it nor read its fields.** Values come from the
   functions of the library, and a caller hands them back, compares them and prints them.
2. **One reveal makes a datatype public whole.** It counts in the default export set and in every set
   that one extends, also when another of those sets only provides the datatype.
3. **Such a datatype is never a Dart enum,** because an enum always shows its values.
4. **The parameters of a hidden constructor keep the form that the Dafny declares,** and the refusals
   for them stay the same.
5. **Hidden fields still count for the export of runtime types.** The datatype is public, and the rule
   on exports speaks of the fields of a public datatype.
6. **What Dart learns about a hidden field is followed as it is for a variable.** Dart narrows the type
   of a private final field after a test, so a match that would then hold dead code is refused.

This amends rule 1 of the entry it updates, and the consequence there that a provided type is as
public as a revealed one. The rule that a public function is total stays. A newtype and a type
synonym that are only provided stay as public as revealed ones.

Two entries are followed and not changed:
`dafny_dart#named-and-optional-dart-parameters-come-only-from-the-dafny` for rule 4, and
`dafny_dart#the-library-exports-exactly-the-runtime-types-its-signatures-use` for rule 5. How the
hidden names are spelled is in `docs/subset.md`.

Hiding the constructors only is rejected because Dafny hides the fields too. Keeping the enum is
rejected because every value would stay in reach. Leaving hidden fields out of the export is
rejected because it would change the entry on exports for no gain to a caller.

### Consequences

* Good, because a lemma about what the library's functions return now holds for every value of the
  datatype that a caller can have.
* Good, because the Dafny author decides, with the export set that Dafny checks already.
* Bad, because a consumer that builds or reads such a value stops compiling. It reveals the type to
  go on.
* Bad, because a library can export a runtime type that a caller meets only in a hidden field.

### Confirmation

The golden case `exports_provides` pins the three shapes and the export, and
`refuse_match_after_field_test` the refusal of rule 6. `translator/test/test/provided_datatypes_test.dart`
builds, reads and matches through functions of the library.

Falsified by: a Dart caller outside the library that builds a value of such a datatype or reads a
field of it, without a cast to `dynamic` or generated code of its own.
