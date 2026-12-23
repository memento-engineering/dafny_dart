---
status: superseded by a-spec-lives-in-the-repository-whose-rule-it-states
date: 2026-12-22
decision-makers:
  - "nico"
consulted:
  - "claude"
informed: []
register:
  spec: 1
  slug: "the-first-spec-and-its-generated-package-live-in-examples-decisions-graph"
  surfaces:
    - "examples/decisions_graph/**"
  obsoletes: []
  updates: []
  obsoleted-by: a-spec-lives-in-the-repository-whose-rule-it-states
  updated-by: []
  bead: "dfd-e8v"
  legacy-id: null
---

# The first spec and its generated package live in examples/decisions_graph for now

## Context and Problem Statement

The first spec, `DecisionGraph.dfy`, verifies logic that runs in the `decisions` repository. The
spec and its generated package could live there or next to the translator, which is still changing
and is not yet public.

## Decision Outcome

**`DecisionGraph.dfy` and its generated Dart package live in this repository under
`examples/decisions_graph/` for now.** (nico's ruling, 2026-12-22.)

1. **The `decisions` repository is touched only on a local branch,** which routes its graph through
   the generated code to run its own tests.
2. **Nothing is pushed there and no pull request is opened until nico rules.**

The logic verified is the target of
`dafny_dart#the-first-verified-target-is-the-decisions-citation-graph`.

### Consequences

* Good, because the spec, the translator and the generated code change together in one repository.
* Good, because `decisions` takes on no dependency before the result has been judged.
* Bad, because the shipped graph code and the verified copy are separate and can drift.
* Bad, because a check against `decisions`' own tests exists only on one machine's local branch.
