---
status: accepted
date: 2026-12-23
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "the-library-exports-exactly-the-runtime-types-its-signatures-use"
  surfaces:
    - "translator/src/Model/RuntimeExports.cs"
    - "translator/src/Emit/LibraryEmitter.cs"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by:
    - dafnys-real-is-translated-to-rational-and-stays-exact
    - the-option-code-points-makes-every-string-of-a-library-a-value-string
  bead: "dfd-046"
  legacy-id: null
---

# A generated library re-exports exactly the runtime types its public signatures use

## Context and Problem Statement

A public signature of a generated library names `ValueSeq`, `ValueSet` or `ValueMap`, which live in
`dafny_values`
(`dafny_dart#generated-collections-are-value-types-from-dafny-values`). A caller could not write the
type of a result without depending on that package itself, and each hand-written wrapper re-exported
a different set.

## Considered Options

* Export all of `dafny_values`.
* Leave the export to each hand-written wrapper.
* Export the types that public signatures use.

## Decision Outcome

**A generated library re-exports exactly those of `ValueMap`, `ValueSeq` and `ValueSet` that its
public signatures use.**

1. **A public signature** is a parameter or result type of a public function, a field type of a
   public datatype, or the right side of a public type synonym, seen through type arguments, tuples
   and synonyms (`RuntimeExports`).
2. **A library without such a use has no `export` line.**
3. **The extension methods of the runtime package are never exported.**

Exporting everything is rejected because it makes the runtime package's whole surface part of each
library's. Leaving it to wrappers is rejected because the generated file is then not usable alone.

### Consequences

* Good, because a caller can write every type of the API with one import.
* Good, because a wrapper library needs no export of its own.
* Bad, because a change to a signature in the Dafny can remove an export that a caller relied on.
* Bad, because a caller that wants `withoutNegativeZero` or division still imports `dafny_values`.

### Confirmation

The golden case `runtime_export`.
