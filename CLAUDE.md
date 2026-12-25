# dafny_dart

A Dart backend for Dafny. Agents write Dafny, Dafny proves it, and this translator emits plain
Dart: no FFI, so the output runs on every Dart platform including Flutter web. The translator is
trusted, not proved. It is tested here, once.

## Layout

- `translator/` — the C# plugin (`DafnyDart.dll`). It extends Dafny's public
  `DafnyExecutableBackend`, overrides `Compile(Program, ...)` and walks the **resolved program**.
  It does not use Dafny's intermediate AST or `SinglePassCodeGenerator`.
- `translator/test/cases/<name>/` — golden cases: `input.dfy` with `expected.dart`, or with
  `expected.refusal` when the translator must refuse the input.
- `packages/` — Dart packages: the runtime library that generated code imports.
- `examples/histories/` — a small verified package: `spec/*.dfy`, the generated Dart and its
  tests. A real spec lives in the repository whose rule it states, not here: the first one, the
  citation graph, is in `memento-engineering/decisions`.
- `docs/decisions/` — the decisions register. Record with the `decide` skill
  (`~/development/engineering.memento/decisions/skills/decide/SKILL.md`) and the `decisions` CLI.

## Commands

```sh
tool/bootstrap.sh                     # once: Dafny 4.11.0, the .NET 8 SDK and Dart 3.14.5 into .tools/ (gitignored)
tool/bootstrap.sh --shared            # optional: one copy in ~/.cache, which each checkout's bootstrap then links
tool/build.sh                         # build translator/bin/DafnyDart.dll
tool/translate.sh in.dfy out/stem     # verify, then write out/stem.dart (the directory must exist)
tool/translate.sh in.dfy out/stem --code-points  # the same, with every string a ValueString
tool/gate.sh                          # every check CI runs (needs node on PATH)
tool/check_generated.sh               # the regeneration check of the gate alone: fails when a generated file is stale
. tool/env.sh && dafny verify in.dfy  # the pinned dafny, dotnet and dart on PATH (bash only)
```

Use the toolchain in `.tools/`, never a system Dart, Dafny or .NET: always go through `tool/` or
`tool/env.sh`.

## Rules

- **Refuse, never guess.** The translator emits Dart only for constructs on its supported list.
  Anything else is an error that names the construct and its source position. A construct is
  supported once a golden case covers it.
- **A plan settles termination.** A plan or design that gives the code of a recursive Dafny
  function, method or lemma also gives its `decreases` clause. For one that calls only itself, the
  clause may be left out when, in every recursive call, the first argument that changes gets
  smaller and, if it is a number, is not negative before the call, because Dafny by default
  compares the parameters in order. A `real` gets smaller only when it falls by at least 1.0, so
  `Halved(x: real, steps: nat)`, which calls `Halved(x / 2.0, steps - 1)`, needs
  `decreases steps`.
- **Pinned to Dafny 4.11.0**, as a plugin. No fork.
- **Integers.** A `newtype` whose constraint fits in ±(2^53−1) is a Dart `int`. Plain `int` and
  `nat` are `BigInt`. Dafny's `/` and `%` are Euclidean; Dart's `~/` truncates.
- **Strings.** Equality only. Length and indexing are refused: Dafny counts Unicode scalar values
  and Dart counts UTF-16 code units. With `--code-points` a string is a `ValueString` that counts as
  Dafny does, a `char` is a Dart `int`, and both are compiled.
- **Generated Dart is committed.** It carries a generated header. CI regenerates it and fails on
  a difference. Never edit a generated file by hand.
- **Readable output.** Sealed classes for datatypes, `switch` for `match`, Dafny doc comments
  carried over. A person must accept the Dart in review.
- **This repository is public.** grid is private: keep its rules, names and details out of
  code, tests, examples and commit messages here.
- Dart follows the memento house set, on Dart 3.14.5 with packages that require `^3.13.0`:
  exhaustive `switch` expressions, fakes not mocks, doc comments on public API, no `print` in lib
  code.

# Project Instructions for AI Agents

This file provides instructions and context for AI coding agents working on this project.

<!-- BEGIN BEADS INTEGRATION v:1 profile:minimal hash:1105d646 -->
## Beads Issue Tracker

This project uses **bd (beads)** for issue tracking. Run `bd prime` to see full workflow context and commands.

### Quick Reference

```bash
bd ready              # Find available work
bd show <id>          # View issue details
bd update <id> --claim  # Claim work
bd close <id>         # Complete work
```

### Rules

- Use `bd` for ALL task tracking — do NOT use TodoWrite, TaskCreate, or markdown TODO lists
- Run `bd prime` for detailed command reference and session close protocol
- Use `bd remember` for persistent knowledge — do NOT use MEMORY.md files

**Architecture in one line:** issues live in a local Dolt DB; sync uses `refs/dolt/data` on your git remote; `.beads/issues.jsonl` is a passive export. See https://github.com/gastownhall/beads/blob/main/docs/core-concepts/sync-concepts.md for details and anti-patterns.

## Agent Context Profiles

The managed Beads block is task-tracking guidance, not permission to override repository, user, or orchestrator instructions.

- **Conservative (default)**: Use `bd` for task tracking. Do not run git commits, git pushes, or Dolt remote sync unless explicitly asked. At handoff, report changed files, validation, and suggested next commands.
- **Minimal**: Keep tool instruction files as pointers to `bd prime`; use the same conservative git policy unless active instructions say otherwise.
- **Team-maintainer**: Only when the repository explicitly opts in, agents may close beads, run quality gates, commit, and push as part of session close. A current "do not commit" or "do not push" instruction still wins.

## Session Completion

This protocol applies when ending a Beads implementation workflow. It is subordinate to explicit user, repository, and orchestrator instructions.

1. **File issues for remaining work** - Create beads for anything that needs follow-up
2. **Run quality gates** (if code changed) - Tests, linters, builds
3. **Update issue status** - Close finished work, update in-progress items
4. **Handle git/sync by active profile**:
   ```bash
   # Conservative/minimal/default: report status and proposed commands; wait for approval.
   git status

   # Team-maintainer opt-in only, unless current instructions forbid it:
   git pull --rebase
   git push
   git status
   ```
5. **Hand off** - Summarize changes, validation, issue status, and any blocked sync/commit/push step

**Critical rules:**
- Explicit user or orchestrator instructions override this Beads block.
- Do not commit or push without clear authority from the active profile or the current user request.
- If a required sync or push is blocked, stop and report the exact command and error.
<!-- END BEADS INTEGRATION -->


## Build & Test

_Add your build and test commands here_

```bash
# Example:
# npm install
# npm test
```

## Architecture Overview

_Add a brief overview of your project architecture_

## Conventions & Patterns

_Add your project-specific conventions here_
