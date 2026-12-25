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
- `docs/subset.md` — every construct the translator accepts, the Dart it becomes and every refusal.
- `docs/decisions/` — the decisions register.

## Commands

```sh
tool/bootstrap.sh                     # once: Dafny 4.11.0, the .NET 8 SDK and Dart 3.14.5 into .tools/ (gitignored)
tool/bootstrap.sh --shared            # optional: one copy in ~/.cache, which each checkout's bootstrap then links
tool/build.sh                         # build translator/bin/DafnyDart.dll
tool/translate.sh in.dfy out/stem     # verify, then write out/stem.dart (the directory must exist)
tool/translate.sh in.dfy out/stem --code-points  # the same, with every string a ValueString
tool/test.sh <part of a name>         # the golden cases that match, or all of them without an argument
tool/generate.sh                      # regenerate every committed generated file
tool/gate.sh                          # every check CI runs (needs node on PATH)
tool/check_generated.sh               # the regeneration check of the gate alone: fails when a generated file is stale
. tool/env.sh && dafny verify in.dfy  # the pinned dafny, dotnet and dart on PATH (bash only)
```

Use the toolchain in `.tools/`, never a system Dart, Dafny or .NET: always go through `tool/` or
`tool/env.sh`.

## Rules

- **Refuse, never guess.** The translator emits Dart only for constructs on its
  [supported list](docs/subset.md). Anything else is an error that names the construct and its
  source position. A construct is supported once a golden case covers it.
- **Generated Dart is committed, and never edited by hand.** Change the Dafny or the translator,
  and regenerate.
- **This repository is public.** Do not name a private repository, or give its rules or details,
  in code, tests, examples, commit messages or the register.
- **Readable output.** A person must accept the Dart in review.

## Work and decisions

- For issue tracking, run `bd prime`.
- For decisions, run `decisions prime` before deciding or changing anything.
