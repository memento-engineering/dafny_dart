---
status: accepted
date: 2026-12-24
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "a-string-of-unicode-scalar-values-is-the-class-value-string"
  surfaces:
    - "packages/dafny_values/lib/src/value_string.dart"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by: []
  bead: "dfd-pls"
  legacy-id: null
---

# A string of Unicode scalar values is a class of its own, named ValueString

Without this entry: A later change could turn the type into a plain sequence of integers, and lose the invariant and the printed text.

## Context and Problem Statement

`dafny_dart#a-library-can-be-translated-with-strings-as-unicode-scalar-values` rules that the strings
of such a library are held in a type of the runtime package. It leaves the name and the shape of that
type open.

## Considered Options

* A plain sequence of integers.
* An extension type over that sequence.
* A class of its own.

## Decision Outcome

**A string of Unicode scalar values is a final class of its own, named `ValueString`, that holds a
sequence and keeps the invariant that every element is a Unicode scalar value.**

1. **The name follows the other value types of the package.** It is not `Text`, which is the name of a
   Flutter widget.
2. **Every way to make one from outside checks the invariant.** A value that breaks it is refused with
   an error and never replaced.
3. **It equals only another string of its own kind.** Text never equals a sequence of numbers or a
   Dart string.
4. **It is not iterable itself; its sequence of code points is.** A reader then sees that the elements
   are numbers.
5. **It shares storage only through the sequence it holds,** under
   `dafny_dart#dafny-values-shares-storage-only-while-stored-positions-never-change`.

A plain sequence is rejected because it can hold numbers that are no scalar values, and because it
prints as a list. An extension type is rejected because it cannot define how it prints, and because at
run time it is the sequence it wraps.

### Consequences

* Good, because text prints as text.
* Good, because holding a string shows that it is well formed.
* Bad, because each string is one more object.
* Bad, because a caller converts at the boundary.
* The choice is falsified if Dart lets an extension type define its own printing and equality.

### Confirmation

`packages/dafny_values/test/value_string_test.dart`.
