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
  slug: "the-translator-stays-a-plugin-pinned-to-dafny-4-11-0"
  surfaces:
    - "translator/DafnyDart.csproj"
    - "tool/bootstrap.sh"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by: []
  bead: "dfd-e2r"
  legacy-id: null
---

# The translator stays a plugin pinned to Dafny 4.11.0, with no fork or upstream pull request

## Context and Problem Statement

The plugin of `dafny_dart#the-translator-is-a-plugin-over-dafnys-resolved-program` builds against
Dafny's assemblies, which can change between releases. A Dart backend could instead be offered to
Dafny itself.

## Decision Outcome

**The translator stays a plugin pinned to Dafny 4.11.0, with no fork and no upstream pull
request.** (nico's ruling, 2026-12-22.)

1. **This is revisited after the first milestone,** and not before.
2. **A newer Dafny release is not adopted by default.** Moving the pin is a change of its own.

### Consequences

* Good, because the milestone depends on no outside review or release.
* Good, because one Dafny version is all that the golden cases have to hold against.
* Bad, because fixes and features in later Dafny releases are not picked up while the pin stands.
* Bad, because the longer the plugin stays outside Dafny, the more an upgrade or an upstream offer
  may cost.
