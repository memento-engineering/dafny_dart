---
status: accepted
date: 2026-12-24
decision-makers:
  - "nico"
consulted:
  - "claude"
informed: []
register:
  spec: 1
  slug: "a-checkout-links-its-toolchain-from-a-shared-cache-of-the-pinned-versions"
  surfaces:
    - "tool/bootstrap.sh"
    - "tool/env.sh"
  obsoletes: []
  updates:
    - "the-toolchain-is-bootstrapped-into-a-gitignored-tools-directory"
  obsoleted-by: null
  updated-by:
    - the-net-sdk-is-pinned-by-version-and-sha-512
  bead: "dfd-duv"
  legacy-id: null
---

# tool/bootstrap.sh links the toolchain from a shared cache when it holds the pinned versions

Without this entry: A change to tool/bootstrap.sh that writes through a link, or that matches a shared copy without its version, breaks other checkouts.

## Context and Problem Statement

`dafny_dart#the-toolchain-is-bootstrapped-into-a-gitignored-tools-directory` has every checkout hold
its own copy of the toolchain, and names that as a cost. A build system that makes a fresh checkout
for each change, and another to check it, pays about 1.4 GB and a download each time, and cannot
work without the network.

## Decision Outcome

**`tool/bootstrap.sh` links a tool from a shared directory in the user's cache when that directory
holds the pinned version, and downloads it into `.tools/` when it does not.** (nico's ruling,
2026-12-24.)

1. **The shared directory is `${XDG_CACHE_HOME:-~/.cache}/dafny_dart/toolchain`.** It is a fixed
   place and not a setting, because a build system may hand a build only the variables it knows.
2. **The version is in the name of each copy,** so a copy of another version is never used, and two
   versions can stand side by side.
3. **Only `tool/bootstrap.sh --shared` writes there.** Setting up a checkout never does, not through
   a link either, so the shared directory can be read-only.

Nothing is installed system-wide still, and commands still reach the toolchain through `tool/`.

### Consequences

* Good, because a new checkout is ready in seconds, without the network.
* Bad, because a shared copy that is damaged breaks every checkout that links to it.
* Bad, because the shared .NET SDK is named by its channel, 8.0, for as long as its patch version is
  not pinned.

### Confirmation

With the shared directory filled and read-only and no network, `tool/bootstrap.sh` sets up a fresh
checkout, and `tool/test.sh` and `tool/generate.sh` pass in it.
