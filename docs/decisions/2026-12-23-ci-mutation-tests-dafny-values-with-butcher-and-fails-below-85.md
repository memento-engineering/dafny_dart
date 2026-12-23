---
status: accepted
date: 2026-12-23
decision-makers:
  - "nico"
consulted:
  - "claude"
informed: []
register:
  spec: 1
  slug: "ci-mutation-tests-dafny-values-with-butcher-and-fails-below-85"
  surfaces:
    - ".github/workflows/ci.yaml"
    - "packages/dafny_values/**"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by:
    - the-mutation-test-runs-in-its-own-workflow-when-the-runtime-library-changes
  bead: "dfd-ag0"
  legacy-id: null
---

# CI mutation-tests dafny_values with butcher and fails below 85%

## Context and Problem Statement

`dafny_values` is the library every generated package imports. It is hand-written and trusted, not
proved, so its tests are the only evidence that it is right. Nothing measured those tests. A first
run of butcher on 2026-12-23 left 23 of 128 viable mutants alive: none gave a wrong result, but the
cost the README promises for an append loop had no test, and a map's hash could ignore its keys or
its values. Three tests closed those, and 14 mutants remain that change nothing a caller can
observe except how much storage a sequence keeps.

## Considered Options

* Run butcher by hand now and then.
* Run it in CI and fail below a threshold.

## Decision Outcome

**CI mutation-tests `packages/dafny_values` with butcher and fails below a mutation score of 85%,
or when any mutant times out.** (nico's ruling, 2026-12-23.)

1. **The threshold sits a little under the measured score,** 89.06%, so that one more mutant no
   caller can observe does not block a change.
2. **A timeout fails the run.** A mutant that times out was neither caught nor shown harmless.
3. **The butcher version is written in the workflow** and moves by an edit there.
4. **Generated code is not mutation-tested.** Its rules are proved. The specs have a check of their
   own kind, `tool/spec_mutants.py`, which is still run by hand.

### Consequences

* Good, because a change to the runtime library that its tests would not notice fails CI.
* Good, because the run takes about a minute.
* Bad, because a survivor that is harmless still lowers the score, and raising the threshold needs
  someone to read the survivors.
* Bad, because the memory rule of sequences, that a queue does not keep every element it ever
  held, still has no test.

### Confirmation

The step "Mutation-test the runtime library" in `.github/workflows/ci.yaml`.
