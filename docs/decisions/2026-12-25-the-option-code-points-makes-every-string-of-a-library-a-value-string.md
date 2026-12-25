---
status: accepted
date: 2026-12-25
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "the-option-code-points-makes-every-string-of-a-library-a-value-string"
  surfaces:
    - "tool/translate.sh"
    - "translator/src/DartBackend.cs"
    - "translator/src/Model/RuntimeExports.cs"
    - "translator/src/Model/NameRules.cs"
    - "translator/src/Model/Constants.cs"
    - "translator/src/Emit/LibraryEmitter.cs"
    - "translator/src/Emit/ExpressionEmitter.Collections.cs"
  obsoletes: []
  updates:
    - "the-library-exports-exactly-the-runtime-types-its-signatures-use"
    - "dafnys-real-is-translated-to-rational-and-stays-exact"
    - "named-and-optional-dart-parameters-come-only-from-the-dafny"
  obsoleted-by: null
  updated-by: []
  bead: "dfd-9ut"
  legacy-id: null
---

# One option of the translation makes every string of a library a ValueString

Without this entry: A later change could drop the line that shows the choice, or rename a declaration in a library translated without the option.

## Context and Problem Statement

`dafny_dart#a-library-can-be-translated-with-strings-as-unicode-scalar-values` rules that an option
of the translation makes the choice for a whole library, and that the generated file has to say which
it is. It leaves open how the option is spelled, who reads it and when the file says it. The string
type that the option brings also meets three rules that were written without it: which runtime types a
library exports, which names Dart needs, and what can be a default value.

## Considered Options

* An option registered with Dafny.
* An argument of the plugin, which the translation script offers as an option of its own.

## Decision Outcome

**The choice is the option `--code-points` of the translation script, handed to the translator as an
argument of its plugin, and the generated header says when it is on.**

1. **The option never reaches Dafny.** A plugin's own arguments are the part of the command line that
   the plugin owns.
2. **An argument the translator does not know stops the run.** A misspelled choice would otherwise
   give the other library without a word.
3. **The generated header says in a line of its own when the option is on, and nothing about it when
   it is off.** A library translated without the option stays as it was, byte for byte. The text of
   the line is not part of this ruling: `LibraryEmitter.Header` holds it, and `docs/subset.md`
   describes it under The generated file.
4. **The rule on what a library exports stands, and its list gains the string type.** The runtime
   types it covers are now `ValueMap`, `ValueSeq`, `ValueSet`, `Rational` and `ValueString`. The new
   one is exported only when a public signature uses it.
5. **The name `ValueString` is on the fixed list of
   `dafny_dart#a-name-dart-cannot-take-is-changed-by-a-fixed-rule-or-refused` only with the option.**
   Only then does generated code use the name for a string. Adding it always would rename a
   declaration in a library translated without the option.
6. **An empty string counts as an empty sequence for the short form** that
   `dafny_dart#generated-dart-uses-primary-constructors-and-two-dot-shorthands` allows. A Dafny
   string is a sequence.
7. **Where Dart needs a constant, a string is refused with the option, the empty string too.** The
   string type of the runtime library has no constant. This amends rule 2 of
   `dafny_dart#named-and-optional-dart-parameters-come-only-from-the-dafny`, which accepts a string
   literal as a default: with the option it does not, and without the option that rule stands whole.
   The rule that an empty collection is a Dart constant speaks of sequences, sets and maps, and it
   stays as it is, also for a sequence of strings. Rule 6 is about how an empty string is written,
   and it makes no constant of it.

### Consequences

* Good, because the generated file shows a choice that its source does not.
* Good, because a wrong spelling of the option cannot pass.
* Bad, because a caller of Dafny who does not use the script has to know the argument of the plugin.
* Bad, because turning the option on can rename a declaration.
* Bad, because a string default that is accepted without the option is refused with it.

### Confirmation

The golden cases `strings_code_points` and `value_string_name`, the refusal cases whose names start
with `refuse_code_points_`, and `tool/test.sh`.

Falsified by: a Dafny pin that no longer hands a plugin its arguments, or a library that needs both
kinds of string.
