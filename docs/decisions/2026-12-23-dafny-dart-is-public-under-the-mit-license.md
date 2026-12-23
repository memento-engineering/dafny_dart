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
  slug: "dafny-dart-is-public-under-the-mit-license"
  surfaces:
    - "LICENSE"
    - "CLAUDE.md"
  obsoletes: []
  updates:
    - "dafny-dart-stays-private-until-the-first-milestone-passes"
  obsoleted-by: null
  updated-by: []
  bead: "dfd-7yk"
  legacy-id: null
---

# dafny_dart is public, under the MIT license

## Context and Problem Statement

`dafny_dart#dafny-dart-stays-private-until-the-first-milestone-passes` kept the repository private
until its first milestone passed and made going public a separate ruling. The milestone passed on
2026-12-23: the verified citation graph agrees with the hand-written one on every input compared,
and the `decisions` test suite passes on it. The `decisions` repository is public and cannot depend
on a private one. The repository had no license.

## Considered Options

* Stay private.
* Public under the MIT license, as `decisions` and Dafny are.
* Public under the BSD 3-Clause license, as `genesis` is.

## Decision Outcome

**`memento-engineering/dafny_dart` is public, under the MIT license.** (nico's rulings,
2026-12-23.)

1. **The license is MIT,** in `LICENSE` at the repository root, with the copyright line the
   organization's other repositories carry.
2. **The rule about private repositories stays in force.** Their details stay out of code, tests,
   examples, commit messages and this register.
3. **Bead data stays off GitHub.** The tracker syncs to a remote of its own, and its address is
   not committed.

### Consequences

* Good, because public repositories can depend on generated packages and on `dafny_values` by git
  reference.
* Good, because the license matches Dafny's and that of the first consumer.
* Bad, because every commit from now on is published at once, with its history.
* Bad, because the packages are not on pub.dev, so a consumer pins a commit.

### Confirmation

`gh repo view memento-engineering/dafny_dart --json visibility` answers `PUBLIC`, and `LICENSE`
holds the MIT text.
