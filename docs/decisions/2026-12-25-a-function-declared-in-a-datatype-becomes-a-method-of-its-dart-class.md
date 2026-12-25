---
status: accepted
date: 2026-12-25
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "a-function-declared-in-a-datatype-becomes-a-method-of-its-dart-class"
  surfaces:
    - "translator/src/Emit/DatatypeEmitter.cs"
    - "translator/src/Model/Members.cs"
    - "translator/src/Check/NameChecker.cs"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by:
    - a-datatype-marked-dart-nullable-has-two-members-for-nullable-dart-values
  bead: "dfd-65f"
  legacy-id: null
---

# A function declared in a datatype becomes a method of its Dart class

Without this entry: A later change could turn functions of a module into methods on its own judgement, rename a method that clashes, or call a static function through a value, and a call in the generated Dart could then reach another declaration than the Dafny call does.

## Context and Problem Statement

The translator refused every function declared in a datatype. A review of a generated package named the
cost: every query returns a result type, each Dart caller writes a switch with two arms to get at the
value, and the author of the spec has no way to give that type a method. Dart has a natural place for
such a function, and Dart's rules for the names inside a class differ from Dafny's.

## Considered Options

* Methods from the Dafny: a function that the author declares in the datatype becomes a method.
* A new way of writing a match that only passes an error on, which leaves the API as it is.

## Decision Outcome

**A compiled function declared in a datatype becomes a method of the Dart class that stands for the
datatype, and nothing else becomes one.**

1. **The author's declaration alone makes a method.** The translator never moves a function of the
   module into a class. The method is written once, on the class that stands for the whole datatype, and
   no subclass overrides it.
2. **A static function is always called through its class,** also where the Dafny calls it on a value.
3. **The default export set decides by the function's own name.** An exported function is public also on a
   datatype that is only provided, and one the set does not name is private also on a revealed datatype.
4. **The value that a public method is called on must be as safe as a parameter.** A Dart caller supplies
   both, so the method is refused where a public function with a parameter of that datatype is refused.
5. **Every clash of names in the class is refused, and none is renamed.** That includes a member that
   would hide a declaration of the library from the methods, whether or not a method uses it today.
6. **A static function of a generic datatype takes the type parameters of the datatype ahead of its
   own,** because they are not in scope in a Dart static method.
7. **The run-time check that covariance brings is accepted.** A method with a parameter of a type
   parameter of its class can throw on an upcast value. The author who chose a method chose that too, and
   can write a function of the module instead.

The first option is taken because the author then decides what the Dart API offers, as
`dafny_dart#named-and-optional-dart-parameters-come-only-from-the-dafny` has it for parameters. The other
option would shorten the generated code and leave every caller with the same switch.

Four entries are applied and not changed:
`dafny_dart#the-default-export-set-decides-what-dart-can-call-and-it-must-be-total` in rules 3 and 4,
`dafny_dart#a-datatype-that-is-only-provided-hides-its-constructors-and-fields` in rule 3,
`dafny_dart#a-name-dart-cannot-take-is-changed-by-a-fixed-rule-or-refused` in rule 5, and
`dafny_dart#the-translator-loops-only-what-dafny-classifies-as-tail-recursive`, under which a method that
calls itself on another value stays recursive. How a method and its calls are spelled, and the list of
clashes, are in `docs/subset.md`.

### Consequences

* Good, because an author can give a result type the methods that its callers need.
* Good, because the Dafny source shows which functions are methods.
* Bad, because adding the first function to a datatype can turn a field name that was accepted into a
  refusal.
* Bad, because moving a function of the module into a datatype changes the Dart API and breaks callers.
* Bad, because a call on an upcast value can pass Dart's static types and still throw.

### Confirmation

The golden case `datatype_methods` pins the methods of the three shapes and their calls. The cases whose
names start with `refuse_method_name_clash` pin rule 5, and `refuse_nat_receiver` pins rule 4.
`translator/test/test/datatype_methods_test.dart` calls each method, and pins the check of rule 7.

Falsified by: a method in generated Dart that the Dafny does not declare in that datatype, or a call in
generated Dart that reaches another declaration than the Dafny call does.
