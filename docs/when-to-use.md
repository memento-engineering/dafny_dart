# When to verify, and when not to

Verification suits a small part of most apps. This page helps you find that part, and tells you
plainly where proving code costs more than it returns.

**In short**

- Verify pure logic that must be right for every input, where you can state the rule more simply
  than the code that implements it.
- Do not verify UI, I/O, timing, text handling, or code whose only honest specification is the
  code itself.
- Expect to prove a few hundred lines of an app, not the app.

## What a proof gives you that tests do not

A test runs the code on one input and checks one answer. A suite does that for the inputs someone
thought of. A proof is a different kind of evidence: Dafny shows that the rule holds for every
input the types allow, or it shows you an input where the rule fails.

![Tests check some inputs; a proof covers every input](images/tests-and-proof.svg)

That is the whole advantage, and it matters most where inputs are too many to try: graphs,
sequences of events, combinations of settings.

A proof has one limit that tests share. It shows the code meets the specification you wrote. It
does not show the specification is what you meant. A person still has to read the rule and agree
with it, which is why the rule should be short.

## What it costs

- **A second language.** The proven part is written in Dafny, with its specification and proof.
  The proof is often longer than the code. An agent can write it, and someone must still read the
  specification.
- **A narrow subset.** The translator accepts pure functions over values. It refuses classes,
  loops, mutation and I/O. Translated with `--code-points`, verified code can take a string apart;
  without that option string length and indexing stay refused. See [the subset](subset.md).
- **A boundary.** Your Dart converts values on the way in and on the way out. Sequences, sets and
  maps cross as the value types in `dafny_values`, and a real as `Rational`, an exact fraction.
- **Some speed.** Generated collections are immutable. Adding one element to a set or a map
  does not copy the rest, but each step still allocates and costs more than a mutable Dart
  collection, and removing an element or replacing a value copies. Plain `int` is a `BigInt`. A real
  is a fraction of two of them, which can grow with every operation. Some
  recursion becomes a loop and some does not, and what stays recursive can overflow the stack on a
  large input. This is fine for rules and poor for hot loops over large data.
- **A recent Dart.** A verified package needs Dart 3.13 or later (Flutter 3.47 or later).
- **Slower change.** Changing proven code means changing its proof. Logic that still moves every
  week will fight you.
- **Trust in the translator.** Dafny proves the Dafny. The translator that turns it into Dart is
  tested, not proven. [How it works](how-it-works.md#what-is-proven-and-what-is-trusted) says
  exactly where the proof stops.

Only the people who change the Dafny need Dafny and .NET. Everyone else builds and runs with Dart
alone. [The case study](case-study-decisions-graph.md) puts numbers on these costs for one real
piece of logic.

## Where it pays

Look for logic with these marks. The more of them, the better the fit.

1. **A rule that must hold for every input.** "Every retired entry leads to one still in force."
   "Undo, then redo, gives back the same state." "A total is never negative." "No two bookings
   overlap."
2. **The rule is simpler than the code.** If you can say what must be true in a sentence, and the
   code that makes it true takes a page, a proof has something to check.
3. **Too many inputs to test.** Anything shaped like a graph, a sequence, or a product of options.
4. **A wrong answer is costly or silent.** Money, permissions, merges, migrations: places where a
   mistake does not crash and is found late.
5. **Pure, or can be made pure.** Values in, values out, with no clock, no network and no
   platform.
6. **Settled.** The rule changes rarely.

| Kind of logic | A rule worth proving |
|---|---|
| State machines and reducers | Every reachable state is a legal one, and no event is dropped |
| Graph rules | No cycles; every node reaches a root; an order respects every dependency |
| Permissions and eligibility | Nobody gains access by an action they were not allowed to take |
| Money in whole units | Parts sum to the total; a discount never exceeds the price |
| Merging and conflict resolution | The same result in either order; nothing is lost |
| Scheduling and allocation | No overlap; capacity is never exceeded |
| Undo and history | Undo reverses the last change exactly |
| Validation of parsed data | Anything accepted satisfies every invariant later code relies on |

## Where it does not

| Kind of code | Why it is a poor fit | Do this instead |
|---|---|---|
| UI, layout, animation, navigation | Nothing pure to prove, and correctness is partly a matter of taste | Widget and golden tests |
| I/O, networking, storage, platform calls | Outside the subset, and the hard part is the world, not the logic | Tests with fakes |
| Timers, streams, async orchestration | Outside the subset | Move the decision into a pure function and prove that; test the wiring |
| Most parsing and text handling | The rule is often as long as the code. A parser or a codec whose rule is simpler than its code, such as "decoding what was encoded gives it back", can be verified, with `--code-points` | Parse in Dart, and hand the proven code parsed values |
| Floating-point arithmetic | A real is exact and a `double` rounds, so a proof over reals says nothing about the rounding | Convert at the boundary and prove the rule over exact fractions; test the rounding |
| Formatting, mapping one shape to another, glue | The specification would restate the code, so a proof adds nothing | A few example tests |
| A small, closed set of inputs | A test can try every input, which is already a proof | An exhaustive test |
| Hot loops over large data | Immutable values are copied, and some code recurses | Hand-written Dart with property tests |
| Logic still being worked out | Every change reopens the proof | Tests now; prove it once it settles |

One test applies everywhere: **can you state the rule without describing the code?** "The label
is the name, then a comma, then the city" only describes the code, so there is nothing to prove.
"The result is sorted and has the same elements as the input" does not describe any particular
sort, so there is.

## A quick check

```mermaid
flowchart TD
    A([A piece of logic]) --> B(Is it pure: values in, values out?)
    B -- no --> B2(Can the decision be split<br/>from the I/O and timing?)
    B2 -- no --> T([Test it in Dart])
    B2 -- yes --> C
    B -- yes --> C(Can you state a rule for every input,<br/>more simply than the code?)
    C -- no --> T
    C -- yes --> D(Does it fit the subset?<br/>No mutation, no I/O, and string<br/>indexing only with --code-points)
    D -- no --> T
    D -- yes --> E(Is a wrong answer costly,<br/>or are there too many inputs to test?)
    E -- no --> T
    E -- yes --> V([Verify it])
```

Most logic leaves this chart at "Test it in Dart", and that is the right outcome.

## Where it sits in an app

The proven part is a core of pure functions. Ordinary Dart surrounds it: Dart reads files, parses
text, talks to the network and draws the screen, and passes the core values that are already
parsed.

```mermaid
flowchart LR
    subgraph app [Your app, in ordinary Dart]
        direction LR
        io[Files, network,<br/>parsing, clock]
        ui[State management<br/>and UI]
        ad[A thin adapter:<br/>your types to proven types]
    end
    subgraph pkg [A verified package]
        core[Pure functions,<br/>generated from proven Dafny]
    end
    io --> ad
    ui <--> ad
    ad <--> core
```

Keep the adapter thin. If every type needs its own hand-written wrapper before the app can use
the package, the proven part is cut in the wrong place: move the cut so that fewer, plainer values
cross it.

## What happens to your tests

- **Tests of a proven rule can go.** A test that checks a property Dafny proved repeats the proof
  on one input.
- **Tests of the boundary stay.** Parsing, the adapter and everything else in hand-written Dart is
  as unproven as before.
- **Keep a few examples.** One or two tests through the generated API show a reader how it is
  called, and catch a mistake in the adapter.

Do not expect a suite to shrink by much at first. Most of a typical suite covers file handling,
wiring and presentation, which a proof does not touch. The gain is in what the remaining tests no
longer have to cover: the cases nobody thought of.
