---
name: dafny-dart-deciding-what-to-verify
description: >-
  Use when deciding whether a piece of Dart or Flutter logic should be proven in Dafny and
  translated with dafny_dart, or left as ordinary tested Dart. Use before starting a verified
  package, and when asked to "verify", "prove" or "formally check" some logic.
---

# Deciding what to verify

dafny_dart turns Dafny that has been proven into plain Dart. Proving suits a small part of most
apps. Decide before writing any Dafny, and tell the user when the answer is no.

## The test

Ask these in order. Stop at the first "no" and test the logic in Dart instead.

1. **Is it pure?** Values in, values out: no I/O, clock, network, platform or mutable state. If
   not, can the decision be split from the I/O and timing? Then consider only the decision.
2. **Can you state a rule for every input, more simply than the code?** Write the rule down in
   one sentence before going on. If the only honest rule restates the code ("the label is the
   name, a comma, then the city"), there is nothing to prove.
3. **Does it fit the subset?** Datatypes, pure functions, `match`, sequences, sets, maps, tuples,
   string equality, bounded integers, and reals as exact fractions. No classes, loops, mutation
   or newtype over `real`. Functions as values work inside the package.
   No function crosses the public API. String length and indexing need the option `--code-points`: with it
   verified code can take a string apart, and without it they are refused.
4. **Is a wrong answer costly or silent, or are there too many inputs to test?**

Four yeses: verify it. Anything else: write tests.

## Good fits

- State machines and reducers: every reachable state is legal.
- Graph rules: no cycles, every node reaches a root, an order respects every dependency.
- Permissions and eligibility: nobody gains access by an action they were not allowed to take.
- Money in whole units: parts sum to the total, a discount never exceeds the price.
- Merging and conflict resolution: the same result in either order, nothing lost.
- Scheduling and allocation: no overlap, capacity never exceeded.
- Undo and history: undo reverses the last change exactly.
- A parser or a codec whose rule is simpler than its code: decoding what was encoded gives it back.
  Translate it with `--code-points`, which makes every string of the package a `ValueString`.

## Poor fits, and what to do instead

- UI, layout, animation, navigation: widget and golden tests.
- I/O, networking, storage, platform calls: tests with fakes.
- Timers, streams, async orchestration: move the decision into a pure function, prove that, and
  test the wiring.
- Other parsing and text handling, where the rule would restate the code: parse in Dart and hand the
  proven code parsed values.
- Arithmetic that has to round as a `double` does: tests. If the rule itself does not depend on the
  rounding, prove it over exact fractions (`real`) or whole units such as cents, and convert at the
  boundary.
- Formatting, mapping one shape to another, glue: a few example tests.
- A small closed set of inputs: an exhaustive test, which is already a proof.
- Hot loops over large data: hand-written Dart with property tests. Generated collections are
  immutable: adding one element to a set or a map does not copy the rest, but each step still
  allocates and costs more than a mutable Dart collection, and removing an element or replacing a
  value copies. Some recursion stays recursion.
- Logic that still changes every week: tests now, a proof once it settles.

## What to tell the user

- Name the rule you would prove, in one plain sentence. The user must agree with it: a proof
  shows the code meets the rule, not that the rule is what they meant.
- Say what stays in Dart: parsing that is not itself proven, I/O, the adapter between their types and the proven ones.
- Say what it costs: a second language in the repository, a proof to maintain, and Dafny plus
  .NET for whoever changes the proven code. People who only use the package need Dart alone, at
  version 3.13 or later (Flutter 3.47 or later).
- Expect to prove a few hundred lines of an app, not the app.

To build one, use the `dafny-dart-writing-a-verified-package` skill.
