---
status: accepted
date: 2026-12-24
decision-makers:
  - "Nico Spencer"
consulted: []
informed: []
register:
  spec: 1
  slug: "a-failing-mutation-test-blocks-a-merge"
  surfaces:
    - ".github/workflows/mutation.yaml"
    - "tool/needs_mutation_test.sh"
    - "tool/needs_mutation_test_test.sh"
  obsoletes: []
  updates:
    - "the-mutation-test-runs-in-its-own-workflow-when-the-runtime-library-changes"
  obsoleted-by: null
  updated-by: []
  bead: "dfd-86l"
  legacy-id: null
---

# A failing mutation test blocks a merge

Without this entry: A later change could give the workflow a path filter again, and a pull request would then wait without end for a required check that never starts.

## Context and Problem Statement

The mutation test could fail without stopping anything. The branch rule required only the check
`ci`, and #6 was merged while its mutation run failed with one mutant that timed out. main stayed
red until #9. The check could not simply be required either: its workflow started only for some
paths, and a pull request waits without end for a required check that never starts.

## Decision Outcome

**A failing mutation test blocks a merge in this repository.** (Nico Spencer's ruling, 2026-12-24.)

1. **The check `dafny_values` is required.**
2. **It reports a result on every pull request.** A change that cannot move the score passes
   without a mutation run. A failure to decide whether one is needed fails the check.
3. **The mutation run itself still happens only when it can matter:** when the library, the
   toolchain script, the script that decides or the workflow changes.

This amends
`dafny_dart#the-mutation-test-runs-in-its-own-workflow-when-the-runtime-library-changes`: the
workflow now starts for every change, and what that entry limits is the mutation run inside it.
Its other rulings stay in force. The threshold and the rule on timeouts stay as
`dafny_dart#ci-mutation-tests-dafny-values-with-butcher-and-fails-below-85` sets them.

### Consequences

* Good, because a change that weakens the tests of the runtime library below the threshold cannot
  be merged unnoticed.
* Good, because a change that cannot move the score waits only for a short job.
* Bad, because a mutant that times out on a slow runner now stops a merge until someone looks at it.
* Bad, because the branch rule is a setting on GitHub and not a file here, so nothing in this
  repository shows when it is missing.

This entry is wrong if a pull request can be merged while the check has failed, or if one waits
for a check that never starts.

### Confirmation

The branch rule of main lists the check, and `tool/needs_mutation_test_test.sh` tests the decision.
