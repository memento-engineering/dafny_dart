---
status: accepted
date: 2026-12-22
decision-makers:
  - "nico"
consulted:
  - "claude"
informed: []
register:
  spec: 1
  slug: "dafny-dart-stays-private-until-the-first-milestone-passes"
  surfaces:
    - "AGENTS.md"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by:
    - dafny-dart-is-public-under-the-mit-license
  bead: "dfd-2o2"
  legacy-id: null
---

# The backend lives in dafny_dart, private until the first milestone passes

## Context and Problem Statement

A Dart backend for Dafny belongs to no existing repository of the organization: it serves any
consumer of verified code. It also has nothing to show until a first target works end to end, and
some code it may later serve lives in private repositories.

## Decision Outcome

**The backend lives in its own repository, `memento-engineering/dafny_dart`, which is private until
the first milestone passes.** (nico's ruling, 2026-12-22.)

1. **Going public is a separate ruling.** A passed milestone does not by itself change visibility.
2. **Details of private repositories stay out of it,** in code, tests, examples, commit messages and
   this register, so that nothing has to be cleaned out before it is public.

The first milestone is the target in
`dafny_dart#the-first-verified-target-is-the-decisions-citation-graph`.

### Consequences

* Good, because the work can change shape freely before anyone depends on it.
* Good, because the history is fit to publish from the first commit.
* Bad, because until the ruling, only readers with access can depend on the repository.
* Bad, because an example or test case drawn from a private repository has to be rewritten from
  scratch or left out.
