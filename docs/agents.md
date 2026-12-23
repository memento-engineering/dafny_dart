# Teaching your agent

A coding agent that has never seen `dafny_dart` will guess: it edits generated files, wraps
total functions in `try`, or writes Dafny the translator refuses. The packages here ship
[agent skills](https://agentskills.io/specification) that tell it what to do instead. They work
with Claude Code, Codex, Cursor, Copilot and the other agents Dart's
[`skills`](https://pub.dev/packages/skills) tool supports.

## Which skills there are

| Skill | Ships with | Teaches an agent to |
|---|---|---|
| `dafny-values-calling-verified-code` | `package:dafny_values` | Call generated code correctly: convert collections, keep values comparable by content, read results with `switch`, and never edit a generated file |
| `dafny-dart-deciding-what-to-verify` | this repository | Decide whether a piece of logic should be proven or tested, and say so |
| `dafny-dart-writing-a-verified-package` | this repository | Write Dafny the translator accepts, state rules as lemmas, run the translator, handle a refusal, and never weaken a rule to make a proof pass |
| `histories-undo-history` | `package:histories` | Use the example package, as a model for the skill your own package ships |

```mermaid
flowchart LR
    subgraph repo [The dafny_dart repository]
        s1[skills/<br/>deciding, writing]
    end
    subgraph pkgs [Packages your app depends on]
        s2[dafny_values/skills/<br/>calling verified code]
        s3[a verified package's skills/<br/>its API and its rules]
    end
    s1 -- "skills add (git)" --> a[Your agent's<br/>skills folder]
    s2 -- "skills get" --> a
    s3 -- "skills get" --> a
```

## If your app uses a verified package

Run this in the app. It finds the skills of every package the app depends on and installs them
where your agent looks:

```sh
dart run skills@ get
```

Run it again after you upgrade packages. Skills are versioned with the package, so the agent's
instructions match the API you have.

## If you write verified packages

Add the two authoring skills from this repository, then get the package skills as above:

```sh
dart run skills@ add memento-engineering/dafny_dart
dart run skills@ get
```

The authoring skill points the agent at a checkout of this repository for the translator and for
[the subset reference](subset.md), so the agent needs to know where that checkout is.

## Shipping a skill with your own package

A verified package should teach agents its own API and, above all, its rules: what was proven,
so that an agent neither guards against cases that cannot happen nor writes tests for them.

```sh
dart run skills@ create
```

This makes `skills/<package>-<name>/SKILL.md`. The directory name must start with the package
name. Say what the functions do, list the proven rules in plain words, and give the conditions
callers must meet. [`examples/histories/skills`](../examples/histories/skills) is a short one to
copy from.
