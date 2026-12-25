---
status: accepted
date: 2026-12-23
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "the-mutation-test-runs-in-its-own-workflow-when-the-runtime-library-changes"
  surfaces:
    - ".github/workflows/mutation.yaml"
  obsoletes: []
  updates:
    - "ci-mutation-tests-dafny-values-with-butcher-and-fails-below-85"
  obsoleted-by: null
  updated-by:
    - a-failing-mutation-test-blocks-a-merge
  bead: "dfd-3n3"
  legacy-id: null
---

# The mutation test runs in its own workflow, when the runtime library changes

## Context and Problem Statement

`dafny_dart#ci-mutation-tests-dafny-values-with-butcher-and-fails-below-85` put the butcher run
into the `ci` workflow as a step and said the run takes about a minute. That was measured on a
developer machine. On a GitHub runner the step took 8 minutes, with a suite baseline of 42 seconds
against 15, and the whole `ci` job went from 3 minutes to 11 for every change, including the many
that cannot move the score.

## Considered Options

* Keep the step in the `ci` job.
* A workflow of its own that runs when the library, its tests or the check itself change.

## Decision Outcome

**The butcher run has a workflow of its own, `mutation`, which runs only when
`packages/dafny_values`, `tool/bootstrap.sh` or the workflow file changes.**

1. **The gate is unchanged:** a score below 85% or any timeout fails the run.
2. **It runs on every core of the runner,** because each mutant runs the whole suite.
3. **The `ci` workflow no longer runs butcher.**

The amended entry stays in force, except that the run takes minutes on a runner, not about one,
and that the step is in `.github/workflows/mutation.yaml`.

### Consequences

* Good, because a change that cannot move the score does not wait for it.
* Bad, because a new butcher release or a new runner image can change the score between two runs
  of the check, and the next change to the library is the one that finds out.

### Confirmation

`.github/workflows/mutation.yaml`.
