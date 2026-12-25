---
status: accepted
date: 2026-12-25
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "a-character-is-a-dart-int-and-no-dart-caller-passes-one-in"
  surfaces:
    - "translator/src/Check/TypeChecker.cs"
    - "translator/src/Check/SubsetChecker.cs"
    - "translator/src/Model/ElementParameters.cs"
    - "translator/src/Emit/StringLiteral.cs"
  obsoletes: []
  updates:
    - "the-default-export-set-decides-what-dart-can-call-and-it-must-be-total"
  obsoleted-by: null
  updated-by: []
  bead: "dfd-en7"
  legacy-id: null
---

# A character is a Dart int, and no Dart caller passes one in

Without this entry: A later change could give a public function a character parameter, or let a string into generic code over sequences, and break a proof that nothing in Dart checks.

## Context and Problem Statement

`dafny_dart#a-library-can-be-translated-with-strings-as-unicode-scalar-values` rules that a library
translated with the option can take its strings apart, and that characters are compiled there. It
leaves open what a character is in Dart. Three things follow from the answer. Hand-written Dart calls
the library with arguments that no proof covers. Generic code holds its sequences in another Dart type
than a string has. And a person has to be able to review a parser that is full of character literals.

## Considered Options

* A plain Dart integer.
* A type of its own for a character.
* For generic code: a refusal, or a conversion between the two sequence types at the call.

## Decision Outcome

**With the option a character is a plain Dart integer that holds its Unicode scalar value, and no Dart
caller passes one in.**

1. **A character has no type of its own in Dart.** Dart has none to offer, and the elements of the
   string type are such integers already.
2. **A character literal is written in hexadecimal, and a readable one has the character beside it in a
   comment.** A bare number cannot be reviewed in a parser. `docs/subset.md` says under Strings which
   characters count as readable.
3. **A public function takes no character, at any depth of a parameter's type.** A caller could pass an
   integer that the proof ruled out. This extends rule 4 of
   `dafny_dart#the-default-export-set-decides-what-dart-can-call-and-it-must-be-total`, which speaks of
   natural numbers, for the same reason. The value that a public method is called on counts as a
   parameter, as rule 4 of
   `dafny_dart#a-function-declared-in-a-datatype-becomes-a-method-of-its-dart-class` has it. A string is
   allowed, because no string holds anything but characters, and result types stay unrestricted.
4. **A sequence of characters is always the string type and never a sequence of integers, and the
   translator never converts between the two.** So a character is refused as a type argument where the
   function or the datatype holds a sequence of that type parameter, and it is accepted everywhere else.
   `docs/subset.md` defines under Types when a declaration holds one. What a function does inside its
   body does not count, because such a sequence never meets a string. A function declared in a datatype is
   judged by its own signature, so one that holds a sequence does not keep characters out of the datatype.
5. **A character is no default value.**
   `dafny_dart#named-and-optional-dart-parameters-come-only-from-the-dafny` closes that list. This entry
   follows it and does not amend it.

A type of its own is rejected because every index and every literal would need a wrapper, for a value
that comes out of a string as an integer. A conversion at a generic call is rejected because it copies
the text and nothing in the Dafny shows that cost.

### Consequences

* Good, because a parser or a codec can be verified.
* Good, because a public function needs no check of its own: the string type checks its content once.
* Bad, because a Dart signature shows an integer where the Dafny says a character.
* Bad, because a generic helper over sequences has to be written again for strings.

### Confirmation

The golden case `strings_inspect`, and the refusal cases whose names start with
`refuse_code_points_char_`.

Falsified by: a Dart type for a Unicode scalar value, or a generic function over sequences that a
string has to pass through.
