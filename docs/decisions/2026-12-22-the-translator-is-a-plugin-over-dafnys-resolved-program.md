---
status: accepted
date: 2026-12-22
decision-makers:
  - "nico"
consulted: []
informed: []
register:
  spec: 1
  slug: "the-translator-is-a-plugin-over-dafnys-resolved-program"
  surfaces:
    - "translator/DafnyDart.csproj"
    - "translator/src/**"
    - "tool/translate.sh"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by: []
  bead: "dfd-i34"
  legacy-id: null
---

# The translator is a C# plugin over Dafny's resolved program

## Context and Problem Statement

The goal is that agents write Dafny, Dafny proves it, and a backend emits plain Dart with no FFI.
Dafny 4.11.0 has no Dart target, and there are three places to build one. All three were tried
against that version.

## Considered Options

* A backend written in Dafny over the intermediate AST.
* A C# subclass of `SinglePassCodeGenerator`.
* A C# plugin that walks the resolved program.

## Decision Outcome

**The translator is a C# plugin that extends the public `DafnyExecutableBackend`, overrides
`Compile(Program, ...)` and walks Dafny's resolved program.** (nico's ruling, 2026-12-22.)

1. **It runs as `dafny build -t:dart --plugin`.** `dafny translate` has a fixed list of targets.
2. **It uses neither the intermediate AST nor `SinglePassCodeGenerator`.**
3. **It refuses every construct that is not explicitly supported,** instead of emitting something
   doubtful.
4. **The translator is trusted and not proved.** It is tested in this repository.

The Dafny-written route is rejected because it loses what readable Dart needs: `match` arrives as
if-chains, and subset-type bounds and the 53-bit range are gone. The subclass is rejected because it
cannot be a plugin: `TypeName` and `TypeName_Companion` are `internal abstract`, so the compiler
rejects the subclass (CS0115, CS0534) and it would need a fork.

### Consequences

* Good, because `match`, type constraints, names and doc comments reach the printer intact.
* Good, because Dafny needs no fork.
* Bad, because the plugin handles ghost code, comprehensions and recursion itself.
* Bad, because a valid Dafny program outside the supported list does not translate.
