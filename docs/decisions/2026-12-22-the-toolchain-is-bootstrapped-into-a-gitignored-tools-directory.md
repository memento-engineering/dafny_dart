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
  slug: "the-toolchain-is-bootstrapped-into-a-gitignored-tools-directory"
  surfaces:
    - "tool/bootstrap.sh"
    - "tool/env.sh"
    - ".gitignore"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by:
    - a-checkout-links-its-toolchain-from-a-shared-cache-of-the-pinned-versions
    - the-net-sdk-is-pinned-by-version-and-sha-512
    - the-repository-pins-dart-3-14-5-and-generated-packages-require-dart-3-13
  bead: "dfd-00y"
  legacy-id: null
---

# tool/bootstrap.sh puts the toolchain in a gitignored .tools directory, not on the system

## Context and Problem Statement

Building and testing the translator needs Dafny and a .NET SDK. Neither is installed on the owner's
machine, and a version installed system-wide can differ from the one the translator is pinned to
(`dafny_dart#the-translator-stays-a-plugin-pinned-to-dafny-4-11-0`).

## Decision Outcome

**`tool/bootstrap.sh` downloads the Dafny 4.11.0 release and the .NET 8 SDK into a gitignored
`.tools/`, and nothing is installed system-wide.** (nico's ruling, 2026-12-22.)

1. **The Dafny archive is checked by SHA-256** before it is unpacked.
2. **Commands reach the toolchain through `tool/`,** by its scripts or by `tool/env.sh`.

### Consequences

* Good, because a checkout gets the pinned versions with one command and leaves the machine as it
  was.
* Bad, because every checkout holds its own copy of the toolchain and needs the network once.
* Bad, because the .NET SDK is taken from the 8.0 channel by Microsoft's install script, so its
  patch version is not pinned and the repository keeps no checksum for it.
* Bad, because a platform without a pinned Dafny archive is refused.

### Confirmation

`tool/bootstrap.sh` exits non-zero when the downloaded Dafny archive does not match the recorded
SHA-256.
