---
status: accepted
date: 2026-12-23
decision-makers:
  - "nico"
consulted:
  - "claude"
informed: []
register:
  spec: 1
  slug: "a-library-can-be-translated-with-strings-as-unicode-scalar-values"
  surfaces:
    - "tool/translate.sh"
    - "packages/dafny_values/lib/**"
    - "translator/src/Check/TypeChecker.cs"
    - "docs/subset.md"
  obsoletes: []
  updates:
    - "bounded-newtypes-are-dart-int-and-plain-int-and-nat-are-bigint"
  obsoleted-by: null
  updated-by: []
  bead: "dfd-emk"
  legacy-id: null
---

# A library can be translated with its strings as sequences of Unicode scalar values

## Context and Problem Statement

A Dafny `string` is a Dart `String` that supports only literals, equality and concatenation
(`dafny_dart#bounded-newtypes-are-dart-int-and-plain-int-and-nat-are-bigint`). Length, indexing,
slices, membership, prefix comparison and `char` are refused, because Dafny counts Unicode scalar
values and Dart counts UTF-16 code units. Verified code therefore cannot take text apart, and a
parser or a codec cannot be written in the subset.

Dafny 4.11.0 does not allow a `newtype` over `seq<char>`, so an author cannot ask for another
representation with a type of their own.

## Considered Options

* Every string in every generated library becomes a sequence of code points.
* The choice is made for each generated library, when it is translated.
* Strings stay as they are, and an author writes over a sequence of a bounded code-point type,
  with conversions in the runtime library.

## Decision Outcome

**A library can be translated with its strings as sequences of Unicode scalar values, and the
choice is made for the whole generated library by an option of the translation.** (nico's ruling,
2026-12-23, on the agent's proposal.)

1. **Without the option nothing changes.** A string is a Dart `String` with literals, equality and
   concatenation, and everything else stays refused.
2. **With the option, every string of the library is a value of a type in `dafny_values` that holds
   Unicode scalar values,** and length, indexing, slices, membership, prefix comparison and `char`
   are compiled.
3. **All modules of one generated library are translated the same way,** so the translator never
   converts between the two representations.
4. **The conversion from a Dart `String` throws on a lone surrogate.** Dafny's proofs take every
   `char` for a Unicode scalar value, and replacing input silently would be a guess. A caller who
   wants a replacement character calls Dart's `toWellFormed()` first.

Code points for every string are rejected because a library that never looks inside a string
would pay in every signature and gain nothing. A bounded code-point type written by the author is
rejected as the main route because the spec could then use no character or string literal.

### Consequences

* Good, because a parser or a codec can be verified, and a library that only compares strings
  keeps `String` in its Dart.
* Bad, because one spec gives two different Dart libraries depending on an option that the source
  does not show; the generated file has to say which it is.
* Bad, because with the option a string literal is no longer a Dart constant.
* Bad, because a caller of such a library converts text on the way in and on the way out.
