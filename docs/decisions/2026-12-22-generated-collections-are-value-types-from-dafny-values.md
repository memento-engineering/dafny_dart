---
status: accepted
date: 2026-12-22
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "generated-collections-are-value-types-from-dafny-values"
  surfaces:
    - "packages/dafny_values/**"
    - "translator/src/Emit/TypeEmitter.cs"
    - "translator/src/Emit/ExpressionEmitter.Collections.cs"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by:
    - dafny-values-shares-storage-only-while-stored-positions-never-change
  bead: "dfd-b4s"
  legacy-id: null
---

# Generated collections are immutable value types from a runtime package, dafny_values

## Context and Problem Statement

Dafny compares sequences, sets and maps by content. Dart's `List`, `Set` and `Map` compare by
identity. A set of sets, a map keyed by a sequence and a datatype with a sequence field all need the
inner collection to answer `==` and `hashCode` by content. This was an agent seat's own call, made
while building the translator; nico has not ruled on it.

## Considered Options

* Plain Dart collections, with equality applied where values are compared.
* Immutable value types in a runtime package that generated code imports.

## Decision Outcome

**Generated Dart uses `ValueSeq`, `ValueSet` and `ValueMap`, immutable value types with `==` and
`hashCode` by content, from a runtime package named `dafny_values` that depends on `dart:core`
only.**

1. **Sets and maps iterate in insertion order,** never in an order that depends on hash codes.
2. **The package is not named `dafny_runtime`,** the name Dafny's own complete runtimes use,
   because it serves a subset and is not Dafny's.

Equality at the use sites is rejected because it does not reach a collection nested inside another
collection.

### Consequences

* Good, because generated classes compare every field with `==`, and nested collections stay equal
  by content.
* Good, because a consumer takes on no dependency beyond the package itself, on the web too.
* Bad, because hand-written Dart converts at the boundary, and each conversion can copy.
* Bad, because a Dart `List` put inside a `ValueSet` still compares by identity and breaks the
  equality the verified code relies on.
* Bad, because appending, union and map update copy, so building a result one element at a time is
  quadratic.
* Bad, because `values` is not literally a faculty, craft or achievement, as the organization's rule
  for package names words it. It is also not an agent-noun.
