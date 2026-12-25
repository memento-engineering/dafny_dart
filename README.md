# dafny_dart

A Dart backend for [Dafny](https://dafny.org). You write a specification and its code in Dafny,
Dafny proves the code meets the specification, and `dafny_dart` writes the proven code out as
plain Dart.

The Dart it writes has no FFI and no native binary, so it runs wherever Dart runs, Flutter web
included. An app depends on the result like any other package and needs neither Dafny nor .NET.

> **Status: early.** The translator is being built against its first real package and is not
> published. It is pinned to Dafny 4.11.0.

## What it is for

Some logic is worth proving instead of testing: a rule that must hold for every input, where a
missed case costs more than a failed build. Dafny can prove such a rule. `dafny_dart` lets a Dart
or Flutter app use the proven code directly.

The intended shape is a small package of pure logic, proven once, with the rest of the app
written in ordinary Dart around it. Parsing, files, network and UI stay in Dart. They hand the
proven package values that are already parsed.

## An example

This Dafny:

```dafny
module Citations {
  /** Where a citation points. */
  datatype Target = Local(text: string) | Remote(register: string, text: string)

  /** The state of an entry. */
  datatype Status = Accepted | Rejected | Superseded(successor: Target)

  function Describe(status: Status): string {
    match status
    case Accepted => "accepted"
    case Rejected => "rejected"
    case Superseded(successor) => "superseded by " + successor.text
  }
}
```

becomes a sealed class for each datatype, with one final subclass for each constructor, and a
function with a `switch`:

```dart
/// The state of an entry.
sealed class const Status();

final class const Superseded(final Target successor) extends Status {
  @override
  bool operator ==(Object other) =>
      other is Superseded && other.successor == successor;

  // hashCode and toString follow.
}

String describe(Status status) => switch (status) {
  Accepted() => 'accepted',
  Rejected() => 'rejected',
  Superseded(:final successor) => 'superseded by ' + successor.text,
};
```

The excerpt leaves out `Target` and the other two subclasses. Lemmas, ghost functions and
specifications are not written out at all. They exist for the proof.

The generated Dart uses current language features, so a package that holds it needs **Dart 3.13
or later** (Flutter 3.47 or later). The translator's own tools bring their own Dart.

## What is proven and what is not

- **Proven:** the Dafny code meets its specification. Dafny checks this before any Dart is
  written, and a failed proof writes nothing.
- **Trusted, not proven:** the translator. It is tested in this repository against expected
  output for every construct it accepts.
- **Not covered:** the Dart you write around the generated code. A function you can call from
  Dart therefore takes no precondition: it must give an answer for every input.

## What Dafny it accepts

The translator accepts a deliberate subset: datatypes, pure functions, `match`, sequences, sets,
maps, tuples, strings, integers and reals. It refuses everything else with an error that names the
construct and its position. It never guesses.

Classes, methods, loops, the heap and traits are outside the subset.

Four rules are worth knowing early:

- **Integers.** A `newtype` whose range fits in 53 bits becomes a Dart `int`, which is exact on
  the web. Plain `int` and `nat` become `BigInt`.
- **Reals.** Dafny's `real` is an exact number and becomes `Rational`, an exact fraction. A `double`
  converts in exactly and out with one rounding. A `newtype` over `real` is refused.
- **Strings.** You can compare and join strings. Length and indexing are refused by default, because
  Dafny counts Unicode characters and Dart counts UTF-16 code units. With the option `--code-points`
  verified code can take a string apart, so a parser or a codec can be verified when its rule is
  simpler than its code. Every string of the library is then a `ValueString`.
- **Equality.** Dafny compares values by content. Generated classes define `==` and `hashCode`
  to match, and sequences, sets, maps and reals use the value types in
  [`packages/dafny_values`](packages/dafny_values).

[`docs/subset.md`](docs/subset.md) is the full reference: every accepted construct, the Dart it
becomes, and every refusal.

## Is it for you?

For a small part of most apps, yes. It pays for pure logic that must be right for every input,
where the rule is simpler than the code: state machines, graph rules, permissions, money in whole
units, merges. It does not pay for UI, I/O, timing, text handling or glue.

[When to verify, and when not to](docs/when-to-use.md) covers both sides and what it costs.

## Translating a file

Set up the pinned Dafny, .NET and Dart once. They go into `.tools/` inside this checkout, and
nothing is installed system-wide:

```sh
tool/bootstrap.sh
tool/build.sh
tool/gate.sh              # only for changing this repository: runs every check CI runs (needs node)
tool/check_generated.sh   # only for changing this repository: fails when a generated file is stale
```

With several checkouts on one machine, run `tool/bootstrap.sh --shared` first. It keeps one copy in
`~/.cache/dafny_dart/toolchain`, and `tool/bootstrap.sh` then links to it instead of downloading.

Then translate. Dafny verifies the file first:

```sh
mkdir -p out
tool/translate.sh my_rules.dfy out/my_rules   # writes out/my_rules.dart
```

Commit the generated file. It carries a header that names its source, and it is not edited by
hand: change the Dafny and translate again.

[The case study](docs/case-study-decisions-graph.md) tells what the first real use found, what
it cost and where it was worse than the code it replaced.

[Writing a verified package](docs/writing-a-verified-package.md) goes from an empty file to a
package an app can call.

## Working with an agent

The packages ship agent skills, so a coding agent knows how to call verified code and how to
write it. In an app that depends on a verified package:

```sh
dart run skills@ get
```

[Teaching your agent](docs/agents.md) lists the skills and how to add the authoring ones.

## In this repository

| | |
|---|---|
| [`docs/`](docs/index.md) | when to use it, how it works, a worked example, a case study and the subset reference |
| [`packages/dafny_values`](packages/dafny_values) | the value types generated code imports |
| [`examples/histories`](examples/histories) | a small proven package, built step by step in [the guide](docs/writing-a-verified-package.md) |
| [`skills/`](skills) | agent skills for deciding what to verify and writing a verified package |
| `translator/` | the translator, a Dafny plugin written in C# |
| `tool/` | setup, build, translate and check scripts |

## License

MIT. See [LICENSE](LICENSE).
