---
status: accepted
date: 2026-12-23
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "named-and-optional-dart-parameters-come-only-from-the-dafny"
  surfaces:
    - "translator/src/Emit/ParameterEmitter.cs"
    - "translator/src/Model/Constants.cs"
    - "translator/src/Check/DeclarationChecker.cs"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by:
    - an-empty-collection-is-a-dart-constant-and-can-be-a-default-value
    - the-option-code-points-makes-every-string-of-a-library-a-value-string
  bead: "dfd-lbw"
  legacy-id: null
---

# Dart parameters are named or optional only where the Dafny says so

## Context and Problem Statement

A Dart signature with many positional parameters of one type is easy to call wrongly. The translator
could name or default parameters by its own judgement, which would make a signature impossible to
predict from the Dafny and could change it when an unrelated field is added.

## Considered Options

* A heuristic, such as naming every field of a constructor with more than three.
* Only what the Dafny says.

## Decision Outcome

**A Dart parameter is named or optional only when the Dafny makes it so: `nameonly` becomes a named
parameter and a default value an optional one, for functions and constructor fields alike.**

1. **Nothing is named or made optional by heuristic.**
2. **A default value must be a Dart constant:** `true` or `false`, a string literal, a
   bounded-newtype literal, an enum value, or a constructor of such values. Anything else is refused.
3. **An order Dart does not have is refused,** such as a positional default beside a `nameonly`
   parameter. The translator does not turn it into a named one.

A nullable parameter with a fallback in the body is not used for other defaults, because it would
put a value into the signature that the Dafny type does not have.

### Consequences

* Good, because the Dart signature follows from the Dafny declaration alone.
* Good, because an author controls the calling convention in the source.
* Bad, because a default of type `int`, `nat` or a collection is refused, though Dafny allows it.
* Bad, because a signature stays positional until its author writes `nameonly`.

### Confirmation

The golden cases `named_parameters`, `default_parameters` and the `refuse_default_*` cases.
