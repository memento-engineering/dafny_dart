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
  slug: "subset-md-keeps-the-reason-for-a-rule-beside-the-rule"
  surfaces:
    - "docs/subset.md"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by: []
  bead: "dfd-iir"
  legacy-id: null
---

# docs/subset.md keeps the reason for a rule beside the rule

## Context and Problem Statement

`docs/subset.md` has 18 paragraphs that begin with "Why": each gives the reason for the rule above
it. The organization keeps rationale out of user documentation
(`memento-engineering#maintainer-and-user-docs-are-separate`), and a bead proposed to cut the
paragraphs or move them to the register. The file has two readers, though. It is the reference for
someone who writes a spec, and it is the statement the golden cases are held to: `tool/test.sh`
cites it for what a case must show. Several of the reasons are written nowhere else.

## Decision Outcome

**`docs/subset.md` keeps the reason for a rule beside the rule.** (nico's ruling, 2026-12-23.)

The paragraphs stay where they are, and a new rule may come with one.

### Consequences

* Good, because a reason that no register entry states is not lost, and a maintainer reads it where
  the rule is.
* Bad, because the user reference is longer than its rules alone, and it is an exception to the
  organization's rule that user documentation carries no rationale.
