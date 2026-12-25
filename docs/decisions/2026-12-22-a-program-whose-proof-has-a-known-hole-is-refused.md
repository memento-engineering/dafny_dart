---
status: accepted
date: 2026-12-22
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "a-program-whose-proof-has-a-known-hole-is-refused"
  surfaces:
    - "translator/src/Check/ProofChecker.cs"
    - "translator/src/Check/AttributeRules.cs"
    - "translator/src/Check/SubsetChecker.cs"
    - "translator/src/Emit/LibraryEmitter.cs"
    - "tool/translate.sh"
    - "tool/generate.sh"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by:
    - a-datatype-marked-dart-nullable-has-two-members-for-nullable-dart-values
  bead: "dfd-pw8"
  legacy-id: null
---

# A program whose proof has a known hole is refused

## Context and Problem Statement

The generated Dart is worth as much as the proof behind it. Dafny accepts several programs whose
proof has a known hole, some with only a warning and some silently: it compiles an included file
without verifying it. This was an agent seat's own call, made while building the translator; nico
has not ruled on it.

## Decision Outcome

**The translator refuses a program whose proof has a known hole, in ghost code too.**

1. **An `assume` statement** is refused, with or without `{:axiom}`.
2. **A ghost declaration without a body** is refused.
3. **An attribute outside a list of verifier-steering ones** is refused. The list is allowed names,
   not forbidden ones, so an attribute nobody has looked at is refused.
4. **A run with `--allow-warnings`** is refused.
5. **A program with a file that the run did not verify** is refused.
6. **Dart made with `--no-verify`,** which exists for tests of the translator, says in its header
   that it is not verified, and may not be committed under `examples/` or `packages/`.

### Consequences

* Good, because committed Dart either rests on a proof run without these holes or says that it does
  not.
* Good, because a new Dafny attribute cannot weaken a proof unnoticed.
* Bad, because a harmless attribute that is not on the list stops the translation until it is added.
* Bad, because an author cannot translate work in progress that still assumes something.
* Bad, because the proof is still only as good as its specification, which a person has to read.

### Confirmation

`tool/generate.sh` exits non-zero when a Dart file under `examples/` or `packages/` carries the
`NOT VERIFIED` line. `tool/test.sh` runs the refusal cases and the checks on includes, warnings and
`--no-verify`.
