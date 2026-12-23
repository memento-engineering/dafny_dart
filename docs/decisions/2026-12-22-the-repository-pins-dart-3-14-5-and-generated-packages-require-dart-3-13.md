---
status: accepted
date: 2026-12-22
decision-makers:
  - "claude"
consulted:
  - "nico"
informed: []
register:
  spec: 1
  slug: "the-repository-pins-dart-3-14-5-and-generated-packages-require-dart-3-13"
  surfaces:
    - "tool/bootstrap.sh"
    - "tool/env.sh"
    - "tool/translate.sh"
    - ".github/workflows/ci.yaml"
    - "packages/dafny_values/pubspec.yaml"
    - "examples/decisions_graph/pubspec.yaml"
    - "examples/histories/pubspec.yaml"
    - "translator/test/pubspec.yaml"
  obsoletes: []
  updates:
    - "the-toolchain-is-bootstrapped-into-a-gitignored-tools-directory"
  obsoleted-by: null
  updated-by: []
  bead: "dfd-o6h"
  legacy-id: null
---

# The repository pins Dart 3.14.5 in .tools, and generated packages require Dart ^3.13.0

## Context and Problem Statement

The golden cases and the committed generated files are in `dart format` form, which follows the SDK
and the language version. The repository built with whatever Dart was on the machine, and CI named
its own version in the workflow file. On 2026-12-22 the owner asked for the newest Dart language
features. Dart 3.13 is the first release with primary constructors. The owner has not ruled on the
language floor, so the floor here is an agent's call and open to change.

## Decision Outcome

**The repository builds, tests and formats with Dart 3.14.5 from `.tools/`, and its packages,
generated ones included, require Dart `^3.13.0`.**

1. **The version is written once,** in `tool/bootstrap.sh`, with a SHA-256 for each supported
   platform. CI uses the SDK the script installs and names no version of its own.
2. **`tool/env.sh` puts that SDK first on PATH,** and the tool scripts source it.
3. **Generated Dart is formatted with language version 3.14 and page width 80,** both stated in
   `tool/translate.sh`.

### Consequences

* Good, because a local run and CI format with the same SDK.
* Good, because generated code may use what Dart 3.13 added.
* Bad, because a consumer on a Dart older than 3.13 cannot use the packages.
* Bad, because every checkout downloads and holds its own Dart SDK.

### Confirmation

`tool/bootstrap.sh` exits non-zero when the downloaded SDK archive does not match the recorded
SHA-256.
