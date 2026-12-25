---
status: accepted
date: 2026-12-22
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "the-default-export-set-decides-what-dart-can-call-and-it-must-be-total"
  surfaces:
    - "translator/src/Model/CompiledProgram.cs"
    - "translator/src/Model/TypeFacts.cs"
    - "translator/src/Check/SubsetChecker.cs"
    - "translator/src/Check/NameChecker.cs"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by:
    - a-character-is-a-dart-int-and-no-dart-caller-passes-one-in
    - a-datatype-that-is-only-provided-hides-its-constructors-and-fields
  bead: "dfd-jja"
  legacy-id: null
---

# The default export set decides what Dart can call, and that must be total

## Context and Problem Statement

Hand-written Dart that calls generated code is not verified. The translator has to know which
declarations Dart can reach, and those have to be safe with any argument the Dart types allow. This
was an agent seat's own call, made while building the translator; nico has not ruled on it.

## Considered Options

* A runtime check of the precondition in the generated function.
* A refusal of a public function that is partial.

## Decision Outcome

**What Dart can call is decided by the module's default export set, and a function Dart can call
must be total.**

1. **A module without an `export` declaration exports everything.** With a default export set, only
   what that set provides or reveals, with the sets it extends, is public. A module with only named
   export sets has no public declaration.
2. **A private declaration gets a leading `_` in Dart.**
3. **A `requires` clause on a public function is refused.**
4. **A parameter of a public function whose type contains `nat` is refused,** looking through type
   arguments, tuples, type synonyms and datatype fields. Result types are not restricted.
5. **A private function may have a precondition,** which is erased, because Dafny proved it at every
   call.

A runtime check is rejected because a function that is public and partial is a decision the author
has to make, and a refusal asks for it.

### Consequences

* Good, because export sets are Dafny's own statement of what a module offers, and Dafny checks
  them.
* Good, because the generated public functions need no checks of their own.
* Bad, because an author has to write an export set, or a total wrapper, to keep a partial helper.
* Bad, because a type exported with `provides` only is as public in Dart as one exported with
  `reveals`.
* Bad, because total in Dafny is not safe from a stack overflow in Dart: a function that recurses
  once per element can still fail on a long sequence.

### Confirmation

The golden cases `refuse_public_requires` and `refuse_nat_parameter` expect the refusals, and
`erasure` and `exports_extend` pin the private names.
