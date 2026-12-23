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
  slug: "generated-dart-is-committed-and-ci-fails-on-a-difference"
  surfaces:
    - "examples/decisions_graph/**"
    - "tool/translate.sh"
    - "translator/src/**"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by: []
  bead: "dfd-d75"
  legacy-id: null
---

# Generated Dart is committed, and CI fails when regeneration differs

## Context and Problem Statement

Dart produced from a Dafny spec can be committed, or generated at the time a package is published.
This repository's CI needs .NET and Dafny either way. The difference is who else needs them.

## Considered Options

* Commit the generated Dart and check it in CI.
* Generate it on publish.

## Decision Outcome

**Generated Dart is committed and reviewed, carries a generated header, and CI regenerates it and
fails on a difference.** (nico's ruling, 2026-12-22.)

1. **Consumers need neither .NET nor Dafny.** They depend on ordinary Dart.
2. **A generated file is never edited by hand.** A change is made in the spec or the translator and
   the file is regenerated.
3. **The output is reviewed like written code,** so it has to be readable.

Generate on publish is rejected because path and git dependents read the tree as committed. It would
serve only consumers of a package published to pub.dev.

### Consequences

* Good, because a path or git dependency works with a Dart SDK alone.
* Good, because a change in what the translator emits shows up as a diff in review.
* Bad, because a change to the translator can rewrite committed files that no spec change touched.
* Bad, because the repository carries derived files, which can be stale until CI says so.
