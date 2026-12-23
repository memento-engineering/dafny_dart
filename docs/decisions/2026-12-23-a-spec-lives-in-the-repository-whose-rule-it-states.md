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
  slug: "a-spec-lives-in-the-repository-whose-rule-it-states"
  surfaces:
    - "examples/**"
    - "docs/writing-a-verified-package.md"
    - "docs/case-study-decisions-graph.md"
  obsoletes:
    - "the-first-spec-and-its-generated-package-live-in-examples-decisions-graph"
  updates: []
  obsoleted-by: null
  updated-by: []
  bead: "dfd-8xx"
  legacy-id: null
---

# A spec lives in the repository whose rule it states

## Context and Problem Statement

`dafny_dart#the-first-spec-and-its-generated-package-live-in-examples-decisions-graph` kept the
first real spec, `DecisionGraph.dfy`, and its generated package in this repository "for now",
while the translator was private and still changing. The `decisions` repository depended on that
package by git reference. Its pull request then held no Dafny: a reviewer there could not see what
was proved, and a change to its rules would have been a commit here.

## Considered Options

* Keep real specs here, as example packages that their users depend on.
* Each spec lives in the repository whose rule it states.

## Decision Outcome

**A spec lives in the repository whose rule it states, beside the Dart generated from it. This
repository holds the translator, the runtime library and small examples made for teaching.**
(nico's ruling, 2026-12-23.)

1. **`DecisionGraph.dfy`, its generated Dart and their tests move to
   `memento-engineering/decisions`.** `examples/decisions_graph` is removed here.
2. **A consumer pins one commit of this repository.** It depends on `dafny_values` at that commit
   and translates with a checkout of the same commit.
3. **The consumer's CI proves its spec and fails on a stale generated file,** because its tests do
   not run Dafny.
4. **`examples/` holds only packages written to teach.** `examples/histories` is the one that the
   guide builds.

### Consequences

* Good, because the rule, its proof and the code that ships are reviewed in one place.
* Good, because a second repository now runs the translator, which tests the path every user
  takes.
* Bad, because this repository no longer regenerates a large real spec on every change: a
  translator change that breaks one shows only when its consumer moves the pin.
* Bad, because a consumer's CI downloads Dafny and the .NET SDK.

### Confirmation

`examples/` holds `histories` only, and `docs/writing-a-verified-package.md` describes the
consumer's setup.
