---
status: accepted
date: 2026-12-22
decision-makers:
  - "nico"
consulted: []
informed: []
register:
  spec: 1
  slug: "the-first-verified-target-is-the-decisions-citation-graph"
  surfaces:
    - "docs/case-study-decisions-graph.md"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by: []
  bead: "dfd-pkr"
  legacy-id: null
---

# The first verified target is the decisions citation graph, with a check for obsoletes cycles

## Context and Problem Statement

The backend needs a first target that is real, pure logic with a property worth proving. The
citation graph of the `decisions` CLI (`cli/dart/decisions/lib/src/graph.dart`) resolves references,
builds edges and derives force. It has no check for cycles: two entries that obsolete each other
both lose force, and `decisions lint` 0.5.2 reports such a register clean.

## Decision Outcome

**The first verified target is the citation graph of the `decisions` CLI, with a new check for
cycles of `obsoletes` edges.** (nico's ruling, 2026-12-22.)

1. **What is verified:** reference resolution, edge building, `forceOf` and the cycle check.
2. **What is proved:** without cycles of `obsoletes` edges, every superseded entry leads to an entry
   that is not superseded.
3. **What stays in Dart:** YAML, files and text parsing. The verified code receives status and
   references already parsed.
4. **The plain Dart lint rule is not built here.** It is bead `dec-c59` in the `decisions`
   repository. The verified cycle check agrees with that bead's acceptance criteria.

The check is over resolved edges of one register, because `DecisionGraph` holds one register
(`decisions#cross-register-force-edges`).

### Consequences

* Good, because the proof covers a fault that lint does not report today.
* Good, because the generated code can be compared with working code on real and random registers.
* Bad, because the cycle rule comes to exist twice, here and in `dec-c59`, and the two can drift.
* Bad, because parsing stays outside the proof, so a fault there is not caught by it.
* Bad, because a cycle that passes through another register is not covered.
