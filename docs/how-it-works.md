# How it works

`dafny_dart` is a backend for the Dafny compiler. Dafny proves a program, and the backend writes
the proven code out as Dart. This page follows one file through that path and says where the
proof stops.

## From Dafny to Dart

```mermaid
flowchart LR
    src[/rules.dfy/] --> verify{Dafny proves<br/>every function<br/>meets its specification}
    verify -- a proof fails --> stop1[Error.<br/>Nothing is written]
    verify -- proven --> check{Is every compiled<br/>construct in<br/>the subset?}
    check -- no --> stop2[Refusal, with the<br/>construct and its position.<br/>Nothing is written]
    check -- yes --> emit[Write Dart,<br/>then dart format]
    emit --> out[/rules.dart/]
```

There are two gates, and each one writes nothing when it fails.

1. **The proof.** Dafny checks every function against its specification and every lemma. This
   step is Dafny's own and the translator has no part in it.
2. **The subset check.** The translator looks at the code that will run and refuses any construct
   it does not explicitly support. It works from a list of what is allowed, so a construct it has
   never seen is refused, not passed through.

Only then does it write Dart. One Dafny file becomes one Dart library.

A proof with a hole in it does not pass the first gate. The translator refuses a file that uses
`assume`, leaves a lemma without a body, or is built with Dafny's warnings allowed, and it has
every included file proven in the same run.

## What is written out and what is not

Dafny code has two parts. Some of it runs. The rest exists to state and prove what the running
part does: specifications (`requires`, `ensures`), lemmas, ghost functions and assertions. Dafny
calls the second part *ghost*.

The translator writes out the running part and drops the ghost part entirely.

```dafny
module Names {
  export provides HeadOr

  /** The first of [names], or [fallback] when there are none. */
  function HeadOr(names: seq<string>, fallback: string): string {
    if |names| == 0 then fallback else Head(names)
  }

  function Head(names: seq<string>): string
    requires |names| > 0
  { names[0] }

  lemma HeadOrNeverFallsBackOnNames(names: seq<string>, fallback: string)
    requires |names| > 0
    ensures HeadOr(names, fallback) == names[0]
  {}
}
```

```dart
/// The first of [names], or [fallback] when there are none.
String headOr(ValueSeq<String> names, String fallback) =>
    names.isEmpty ? fallback : _head(names);

String _head(ValueSeq<String> names) => names[0];
```

- The lemma is gone. It was checked, and it has nothing to run.
- `Head` keeps its body and loses its `requires`. Dafny proved that every call satisfies it.
- `Head` is private in Dart, because the module does not export it. Only proven code can call it.
- The doc comment came across.

The excerpts on this page leave out the header and the import lines. The generated Dart needs
Dart 3.13 or later (Flutter 3.47 or later).

## What is proven and what is trusted

```mermaid
flowchart LR
    subgraph P [Proven]
        p1[Your Dafny code meets<br/>your specification]
    end
    subgraph T [Trusted: tested, not proven]
        t1[The translator]
        t2[dafny_values, the<br/>runtime value types]
        t3[Dafny and<br/>the Dart compiler]
    end
    subgraph Y [Yours to check]
        y1[The specification says<br/>what you meant]
        y2[The hand-written Dart<br/>around the package]
    end
    P ~~~ T ~~~ Y
```

**Proven.** For every input, the Dafny code does what its specification says.

**Trusted.** The translator could, in principle, write Dart that behaves differently from the
Dafny it read. Nothing proves it does not. What stands behind it is testing: each supported
construct has a case with its exact expected Dart, and tests that run that Dart. The rule that it
refuses whatever it does not explicitly support keeps the tested surface small. The runtime value
types are tested the same way, on the Dart VM and compiled for the web.

**Yours to check.** A proof cannot tell that you wrote the wrong rule. And the Dart you write
around the package is ordinary, unproven Dart.

The translator narrows that last gap in three ways, so that unproven callers cannot break what was
proven:

- **A function Dart can call takes no precondition.** The translator refuses a public function
  with a `requires` clause. It must give an answer for every argument.
- **A bounded integer checks its range once.** A Dafny `newtype` with a range becomes a Dart type
  whose constructor throws for a value outside it.
- **Values cannot change underneath the proof.** Generated classes are immutable, and so are the
  sequences, sets and maps in `dafny_values`.

## The life of a generated file

The generated Dart is committed beside its Dafny source. An app that depends on the package gets
ordinary Dart files and never runs the translator.

```mermaid
sequenceDiagram
    actor Author as Rule author
    participant Repo as Repository
    participant CI
    actor Dev as App developer

    Author->>Author: Edit rules.dfy
    Author->>Author: Translate: Dafny proves it,<br/>then rules.dart is written
    Author->>Repo: Commit rules.dfy and rules.dart
    Repo->>CI: Push
    CI->>CI: Prove and translate again
    CI-->>Repo: Fail if the committed Dart differs
    Dev->>Repo: Depend on the package
    Note over Dev: Needs Dart only.<br/>No Dafny, no .NET
```

Three things follow from this.

- **The Dart is reviewed.** It appears in the same change as the Dafny, in a form a Dart reader
  can follow: sealed classes, `switch`, doc comments.
- **It cannot drift.** Translating the same source twice gives the same bytes. CI translates again
  and fails when the committed file differs, so nobody can edit generated code by hand or forget
  to regenerate it.
- **The toolchain stays with the authors.** Only someone changing the Dafny needs Dafny and .NET.

## When the translator refuses

A refusal is a compiler error with a position. It names the construct and says what to write
instead when there is something to write. Export `Head` from the module above, so that Dart could
call it, and the translator answers:

```
names.dfy(10,21): Error: Dart backend: unsupported requires clause on public function 'Head': a function that Dart can call must be total, because Dart callers are not verified; remove the precondition or leave the function out of the module's default export set
```

A refusal is not a bug in your Dafny. It means the code is outside what the translator supports
today. Rewrite it inside the subset, or keep that part in hand-written Dart. [The subset](subset.md)
lists every refusal.
