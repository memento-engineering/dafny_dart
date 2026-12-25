---
status: accepted
date: 2026-12-24
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "the-net-sdk-is-pinned-by-version-and-sha-512"
  surfaces:
    - "tool/bootstrap.sh"
  obsoletes: []
  updates:
    - "the-toolchain-is-bootstrapped-into-a-gitignored-tools-directory"
    - "a-checkout-links-its-toolchain-from-a-shared-cache-of-the-pinned-versions"
  obsoleted-by: null
  updated-by: []
  bead: "dfd-q5w"
  legacy-id: null
---

# The .NET SDK is pinned by version and by the SHA-512 its publisher lists

Without this entry: A later change could go back to a channel or an install script, and two checkouts would then build the translator with different SDKs.

## Context and Problem Statement

`dafny_dart#the-toolchain-is-bootstrapped-into-a-gitignored-tools-directory` names a cost: the .NET
SDK came from a channel, through an install script fetched from the network, so its patch version was
not pinned and the repository kept no checksum for it.
`dafny_dart#a-checkout-links-its-toolchain-from-a-shared-cache-of-the-pinned-versions` names the
shared .NET copy by its channel for as long as that lasts.

## Decision Outcome

**The .NET SDK is pinned to one exact version, and its archive is checked against the SHA-512 its
publisher lists before it is unpacked.**

1. **The version is 8.0.428,** because the existing checkouts were built and tested with it. Moving
   it is a change of its own.
2. **The archive is checked before it is unpacked, and no install script from the network is run.**
3. **The checksum is the SHA-512 the publisher lists,** and not the SHA-256 used for the other tools.
   A reviewer can then compare it with the publisher's own value instead of trusting one download.
4. **The shared copy is named by the exact version,** as the shared-cache entry rules for every tool.
   This ends that entry's exception for .NET.

### Consequences

* Good, because every checkout builds the translator with the same SDK.
* Bad, because a security patch of the SDK arrives only when someone moves the pin.
* Bad, because a shared directory filled before this entry holds no copy under the new name, so
  checkouts download the SDK until the shared directory is filled again.

### Confirmation

`tool/bootstrap.sh` exits non-zero when the SDK archive does not match the recorded checksum.

Falsified by: the publisher no longer listing a SHA-512 for the archive, or no longer serving it.
