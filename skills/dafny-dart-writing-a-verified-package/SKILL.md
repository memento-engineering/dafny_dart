---
name: dafny-dart-writing-a-verified-package
description: >-
  Use when writing or changing Dafny that dafny_dart translates to Dart - creating a verified
  package, adding a function or rule to one, fixing a failed proof, or handling a "Dart backend:
  unsupported" refusal. Covers the accepted subset, the rules a Dart-callable function must meet,
  the commands, and what never to do to make a proof pass.
---

# Writing a verified package

A verified package is an ordinary Dart package whose logic is written and proven in Dafny. The
translator, dafny_dart, writes the proven code out as Dart. You write Dafny; you never write or
edit the generated Dart.

Decide first whether the logic should be verified at all: see
`dafny-dart-deciding-what-to-verify`.

## Where things are

The translator runs from a checkout of the dafny_dart repository. Call its root `$DAFNY_DART`.

```
$DAFNY_DART/tool/bootstrap.sh     # once: Dafny 4.11.0, .NET 8 and Dart into $DAFNY_DART/.tools/
$DAFNY_DART/tool/build.sh         # once, and after the translator changes
$DAFNY_DART/tool/translate.sh <in.dfy> <out-stem>    # proves, then writes <out-stem>.dart
                                  # with --code-points at the end, every string is a ValueString
$DAFNY_DART/docs/subset.md        # the full reference: every construct and every refusal
```

Dafny and .NET are not on the PATH. To run Dafny alone, use bash:
`bash -c '. $DAFNY_DART/tool/env.sh && dafny verify spec/rules.dfy'`.

A package looks like this. `examples/histories` in the checkout is a complete small one.

```
my_rules/
  pubspec.yaml             sdk: ^3.13.0; depends on dafny_values
  README.md                what it does, what is proved, what is trusted
  CHANGELOG.md
  spec/my_rules.dfy        the source: code, rules and proofs
  lib/my_rules.dart        export 'src/my_rules.g.dart';
  lib/src/my_rules.g.dart  generated; never edited by hand
  example/                 a program that uses it
  test/                    a few examples
```

The generated code uses Dart 3.13 syntax. The package, and every app that depends on it, needs
Dart 3.13 or later (Flutter 3.47 or later).

The spec and the generated file belong in the user's own repository, in the repository that owns
the rule, as a package of their own with the layout above. The hand-written code depends on that
package. Do not put generated code inside a hand-written package: its tests, coverage and mutation
runs would then include code that is already proved. Never put a user's spec in the dafny_dart
checkout.

Pin one commit of dafny_dart for both halves. Depend on `dafny_values` by git reference at that
commit (`url: https://github.com/memento-engineering/dafny_dart.git`,
`path: packages/dafny_values`, `ref: <commit>`), and translate with a checkout of the same commit.
Tests do not run Dafny, so they cannot see a stale generated file: add a CI job that checks out
dafny_dart at the pinned commit, runs `bootstrap.sh`, `build.sh` and `translate.sh` on the spec,
then `git diff --exit-code`.

## The loop

1. Write the code as Dafny functions over datatypes.
2. State each rule as a `lemma`.
3. Run `translate.sh spec/my_rules.dfy lib/src/my_rules.g`. It proves first and writes nothing
   if a proof fails or a construct is refused. The output directory must exist.
4. Run `dart analyze` and `dart test` in the package, with Dart 3.13 or later.
5. Commit the `.dfy` and the `.g.dart` together.

## Rules that are not negotiable

- **Never weaken a rule to make it pass.** If a lemma will not prove, the code is wrong, the
  rule is wrong, or the proof needs help. Fix the code or add proof steps. Changing what a lemma
  claims, adding a `requires` to it, or deleting it changes what the user was promised: stop and
  ask them.
- **Never leave a hole.** No `assume`, no `{:axiom}`, no lemma or ghost function without a body,
  no `--allow-warnings`, no `--no-verify`. The translator refuses all of them.
- **Never edit a `.g.dart` file.** Change the Dafny and translate again. CI regenerates the file
  and fails on any difference.
- **Tell the user what was proven.** List the lemmas in plain words when you finish. The user
  has to read the rules and agree that they are the right ones.

## Writing Dafny the translator accepts

Ghost code (lemmas, ghost functions, `requires`, `ensures`, `decreases`, asserts) may use any
Dafny. The limits below apply to the code that runs.

**Use**

- `datatype`, including generic and recursive ones. Name every constructor field.
- `function` and `predicate` with expression bodies: `if`, `match`, calls, recursion.
- `var x := e;` at the start of a function body, a branch or a match case.
- Named and optional parameters, on functions and constructors: `nameonly x: T` is a required
  named parameter in Dart, and `x: T := d` is optional. A default must be a Dart constant: a
  `bool` or string literal, a bounded newtype literal, an empty `seq`, `set` or `map` whose type
  has no type parameter, or a constructor of constants; never a plain `int`, a `real`,
  a collection with elements or a call. After a positional parameter with a default, every
  positional one needs a default, and do not mix positional defaults with `nameonly`.
- `seq`, `set`, `map` and tuples, with the operations in the table below.
- `string` as an opaque value: literals, `==`, `!=`, `+`, and literals as match patterns.
  `translate.sh ... --code-points` writes every `string` of the library as a `ValueString`, which
  counts Unicode scalar values as Dafny does. Use it only for a package that has to look at
  characters: length, index, slices, `in`, prefix `<=` and `<`, displays such as `[c]`, and `char` with
  literals, comparisons, patterns and `as` are compiled with it only. A `char` is a Dart `int`. A public
  function takes a `string` and never a `char`, `+` and `-` on characters are refused (go through `int`),
  a string is no range of a quantifier (recurse over the index), and generic code over `seq<T>` does
  not take a string (write it for `string`). The option costs the caller a conversion
  each way: `ValueString(text)`, which throws a `FormatException` on a lone surrogate, and
  `toString()`. With it a string literal is no match pattern (compare with `if`), and a string is no
  default value. The source does not show the choice: the generated header says
  `// Strings: code points`, and regeneration in CI must pass the same option.
- Bounded integers: `newtype Cents = x: int | 0 <= x < 1_000_000`. The bounds are literals
  within ±9007199254740991. They become a Dart `int`.
- `real`, an exact fraction: `Rational` in Dart, never a `double`. Literals, `+ - * /`, comparisons,
  `r.Floor`, and `as` to and from `int` and bounded newtypes. A public function may take one. A
  `real` literal is not a match pattern: compare with `if`. The fractions can grow with every
  operation.
- `forall x <- c :: P`, `exists x <- c :: P` and `set x <- c | P :: f(x)`, with one variable
  drawn from a sequence, set or map.
- Function values in private functions: lambdas, function-typed parameters and results, and named
  functions as values, so `Map`, `Filter` and `Fold` can be written once. A private function is one that
  the default export set leaves out. Write `->` or `-->`, never `~>`.
- Doc comments, `/** ... */`, on every public datatype and function. They become `///` comments
  for the Dart reader, so write them for that reader and use `[name]` links.

**Do not use** (each is refused)

| Instead of | Write |
|---|---|
| a `method`, a loop, a `function by method` | a recursive `function`; see "Recursion" |
| a `class`, `trait`, array or anything mutable | a `datatype` and functions that return new values |
| a function-typed parameter or result of a public function, or a function in a field, a tuple, a collection or a type argument | data, or a datatype saying which case is wanted; keep the function inside a private function |
| a `newtype` over `real` | a plain `real`, or whole units in a bounded integer |
| `\|s\|`, `s[i]`, slices, `<` or `char` without `--code-points` | translate with the option when the package has to look at characters; otherwise parse in Dart and pass the parsed value in |
| plain `int` where a size is known | a bounded `newtype`; plain `int` and `nat` are a slow Dart `BigInt` |
| `forall i :: 0 <= i < \|s\| ==> P(s[i])` | `forall x <- s :: P(x)` |
| a `const` | a function without parameters |
| `d.(field := v)` | construct the value again |
| `.field` on a field only some constructors have | `match` |
| `:\|`, `{:extern}`, nested modules, subset types | not available; restructure |

**Collections**

| Type | Accepted |
|---|---|
| `seq<T>` | `[]`, `[a, b]`, `\|s\|`, `s[i]`, `s[i..]`, `s[..j]`, `s[i..j]`, `+`, `in`, `==` |
| `set<T>` | `{}`, `{a, b}`, `in`, `+`, `*`, `-`, `<=`, `\|s\|`, `==` |
| `map<K, V>` | `map[]`, `map[k := v]`, `m[k]`, `k in m`, `m[k := v]`, `m.Keys`, `\|m\|`, `==` |

## Recursion

A function that Dafny classifies as tail recursive becomes a `while` loop in Dart and takes input
of any length. So put the recursive call where the body ends: the whole body, a branch of an `if`
or a case of a `match`. One operand may surround it: `+`, `-` or `*` on `int` or `nat`, `+` on a
sequence or string, or on sets a union with the call on the right, `E + F(...)`, or a difference
with the call on the left, `F(...) - E`.
For a set, put the call on the right of `+` or on the left of `-`.

Every other recursion stays recursion, and a large input can overflow the stack. The generated
doc comment then ends with `Recursive: a large input can overflow the stack.` This happens with
a recursive call under `&&`, `||` or `==>`, passed as an argument or bound by a `var`; with two
recursive calls in one expression; with a union of sets with the call on the left; with a
lambda that mentions a parameter that the call changes, the sequence included (bind the element
first, `var first := s[0];`, and use `first` in the lambda); with an accumulator over a `real` or a
bounded newtype; and with functions that call each other (these get no note). A `real` result is
not collected in a loop, but a plain tail call may carry a `real` parameter.

```dafny
// Stays recursive: the call is under `&&`.
function All(names: seq<string>, wanted: string): bool {
  |names| == 0 || (names[0] == wanted && All(names[1..], wanted))
}

// Becomes a loop: the call is a whole branch.
function Has(names: seq<string>, wanted: string): bool {
  if |names| == 0 then false
  else if names[0] == wanted then true
  else Has(names[1..], wanted)
}
```

`dafny verify --show-hints` prints Dafny's verdict for each function. Where inputs can be long,
look for the note in the generated file.

## Functions Dart can call

Hand-written Dart that calls the package is not proven, so the translator makes sure it cannot
break the proof.

- **What is public.** A module without an `export` makes everything public. Give the module a
  default export set to choose: `export provides Start, Undo reveals History`. Everything else
  gets a leading `_` in Dart and stays inside the library.
- **A public function must be total.** No `requires`, and no parameter whose type contains
  `nat`. Give an answer for every input: return the value unchanged, an `Option`, or a result
  datatype that names the failure. Dafny has no exceptions here; failures are values.
- **Private helpers may have `requires`.** Every caller is proven Dafny.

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
}
```

## Stating rules

- Write each rule as a `lemma` whose `ensures` says what must hold. Keep it free of how the code
  works, so that a person can judge the rule without reading the code.
- Use a `ghost function` or `ghost predicate` for vocabulary the rules need.
- Start with an empty body, `{}`. Dafny proves many rules alone. When it cannot, add steps:
  `assert` an intermediate fact, call another lemma, or prove by induction with a recursive call.
- A rule about a private function goes in a lemma, not in an `ensures` on an exported function,
  because an export set may only mention what it exports.

## When something fails

**A proof fails.** Dafny prints the postcondition it could not prove. Decide which is wrong:
the code, the rule, or the proof. Check the code against the rule by hand on a small input
first. A failed proof has usually found a real bug.

**The translator refuses.** The message is
`file(line,col): Error: Dart backend: unsupported <construct>: <reason>`, and the reason says
what to write instead when there is something. Rewrite inside the subset using the table above.
`$DAFNY_DART/docs/subset.md` lists every refusal under "Refusals" and constructs that are
planned but not yet accepted under "Deferred". If the logic cannot be expressed in the subset,
keep that part in hand-written Dart and say so.

**`dart analyze` complains about generated code.** Do not fix the Dart. A private function that
nothing uses should be `ghost`. Anything else is the translator's to fix: report it.

## Finishing

- Keep a few example tests that call the generated API. Do not test what a lemma already proves.
- Ship a skill with the package so that agents of the people who use it call it correctly:
  `dart run skills@ create` in the package, then describe its API and its rules. See
  `examples/histories/skills` for one.
- Report to the user: the rules proven, in plain words; what stayed in Dart; anything refused
  and how you worked around it.
