---
status: accepted
date: 2026-12-24
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "ci-runs-its-checks-through-tool-gate-sh"
  surfaces:
    - "tool/gate.sh"
    - "tool/check_generated.sh"
    - ".github/workflows/ci.yaml"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by: []
  bead: "dfd-bjb"
  legacy-id: null
---

# CI runs its checks through tool/gate.sh, which a contributor runs too

Without this entry: A check added to the workflow alone, or to the gate alone, makes a green local run and a green CI run mean different things.

## Context and Problem Statement

The checks of the `ci` job were written out as steps of its workflow. A contributor who wanted to
know that a change is green had to copy the steps by hand, and a copy drifts from the workflow.

## Decision Outcome

**The checks of the `ci` job live in one script, `tool/gate.sh`. The job calls it, and a contributor
runs the same script.**

1. **A new check is added to the gate and not to the workflow.** The workflow keeps only what sets up
   the runner.
2. **The gate fails without node.** It does not skip the JavaScript run, because a gate that skipped a
   check would pass where CI fails.
3. **The regeneration check compares with the working tree and not with the last commit.** Uncommitted
   work passes when its generated files are current. On a clean checkout, which is what CI has, it is
   the check that `dafny_dart#generated-dart-is-committed-and-ci-fails-on-a-difference` asks for.
4. **The mutation test stays outside the gate,** as
   `dafny_dart#the-mutation-test-runs-in-its-own-workflow-when-the-runtime-library-changes` rules.

### Consequences

* Good, because a contributor can show that a change is green before pushing it.
* Bad, because a run takes minutes and needs node.
* Bad, because a stale generated file is left regenerated in the checkout, so a failing run changes it.

### Confirmation

After its setup steps the `ci` job has one step, and that step runs the gate.
