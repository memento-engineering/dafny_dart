---
status: accepted
date: 2026-12-23
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "a-name-dart-cannot-take-is-changed-by-a-fixed-rule-or-refused"
  surfaces:
    - "translator/src/Model/NameRules.cs"
    - "translator/src/Model/NameTable.cs"
    - "translator/src/Check/NameChecker.cs"
    - "translator/src/Check/VariableScope.cs"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by: []
  bead: "dfd-4xr"
  legacy-id: null
---

# A name Dart cannot take is changed by a fixed rule or refused, never invented

## Context and Problem Statement

Some Dafny names cannot be used as they are in Dart: a reserved word, a type called `other` or
`hashCode` that a generated member would hide, two declarations that map to one Dart name. Several
such programs were accepted and gave Dart that did not compile. A translator that invents a new name
in these cases makes the public API impossible to predict from the source.

## Considered Options

* Rename on collision, with a number or an invented name.
* A few fixed renames, and a refusal for the rest.

## Decision Outcome

**A name Dart cannot take is changed only by a fixed rule listed under "Names" in `docs/subset.md`;
where no such rule makes it valid, the translator refuses it and never invents a name.**

1. **The fixed changes** are the Dart casing, `Prime` for `'`, a leading `_` for a private
   declaration, and one appended `_` for the listed words, for `main`, for a variable that would
   hide a top-level declaration and for the accumulator.
2. **A type name that a generated or inherited member would hide is refused.**
3. **Two declarations or two variables with one Dart name are refused,** as is shadowing
   (`NameChecker`, `VariableScope`).

Numbered names are rejected because adding a declaration could then rename another one.

### Consequences

* Good, because every Dart name follows from its Dafny name by a written rule.
* Good, because a clash is reported at its Dafny position and not by the Dart analyzer.
* Bad, because an author has to rename something that is valid Dafny.
* Bad, because the list of unusable names follows Dart and the generated members, and has to be kept
  complete by hand.

### Confirmation

The golden cases `naming`, `naming_members`, `refuse_name_collision`, `refuse_shadowing` and the
`refuse_type_named_*` cases.
