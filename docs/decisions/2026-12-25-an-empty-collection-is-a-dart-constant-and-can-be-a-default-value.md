---
status: accepted
date: 2026-12-25
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "an-empty-collection-is-a-dart-constant-and-can-be-a-default-value"
  surfaces:
    - "packages/dafny_values/lib/src/value_seq.dart"
    - "packages/dafny_values/lib/src/value_set.dart"
    - "packages/dafny_values/lib/src/value_map.dart"
    - "packages/dafny_values/lib/src/memo.dart"
    - "translator/src/Model/Constants.cs"
  obsoletes: []
  updates:
    - "named-and-optional-dart-parameters-come-only-from-the-dafny"
  obsoleted-by: null
  updated-by: []
  bead: "dfd-ktr"
  legacy-id: null
---

# An empty collection is a Dart constant and can be a default value

Without this entry: A later change could add to the storage of an empty collection, which every use of the constant shares, or accept a default value that Dart cannot make a constant.

## Context and Problem Statement

`dafny_dart#named-and-optional-dart-parameters-come-only-from-the-dafny` lets a default value be a
Dart constant only, and refuses every collection because the runtime collections had no constants. So
a Dart caller had to pass every collection of a generated constructor, the empty ones included,
although the Dafny gave them an empty default.

## Considered Options

* A nullable parameter that the body replaces by an empty collection.
* Empty collections that are Dart constants, with the hash and the keys computed at every use.
* The same, with the hash and the keys kept in a table outside the object.
* The same, with the hash and the keys kept in a cell that each value holds.

## Decision Outcome

**An empty sequence, set or map is a Dart constant, and the translator accepts it as a default value
when its type contains no type parameter.**

1. **An empty constant has no storage that anything could grow.** Every use of a constant shares one
   object, so an operation that adds to an empty collection returns the other operand or builds new
   storage. The rule goes by the length and not by how the value was made.
2. **An empty collection is accepted as a default value when its type contains no type parameter, at
   any depth.** The type of the expression decides, so the rule holds inside a constructor call as
   well. Any other empty collection is refused, because a Dart constant cannot have a type parameter
   among its type arguments. A collection with elements stays refused.
3. **A hash and the keys of a map are still computed at most once.** They are kept in a cell that
   belongs to one value alone. A value made by an empty constructor keeps nothing, because computing
   takes constant time on it.

This amends rule 2 of the entry it updates. The other rules of that entry stay in force, and so does
its rejection of a nullable parameter.

A nullable parameter is rejected because it puts a type into the signature that the Dafny does not
have, and because it takes the constant constructor from the datatype. Computing at every use is
rejected because it changes the documented cost. A table outside the object is rejected because
every hash would then need a lookup.

An empty constant that is seen to hold an element falsifies this decision. So does a default that
differs from an empty collection of its type.

### Consequences

* Good, because a Dart caller leaves out what the Dafny gives an empty default.
* Good, because a datatype with such a field keeps its constant constructor.
* Bad, because a generic function or datatype cannot have an empty collection of its own type
  parameter as a default.
* Bad, because each collection that is not made by an empty constructor allocates a cell, and a map
  two.

### Confirmation

The tests of `packages/dafny_values` compare the constants with other empty collections and add to
them. The golden cases for default values hold the accepted and the refused forms.
