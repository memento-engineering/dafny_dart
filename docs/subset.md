# The compiled subset and its Dart

This is the reference the translator is held to. It says which Dafny the translator compiles, what
Dart each construct becomes, and what the translator refuses. The golden cases under
`translator/test/cases/` pin every rule here to exact output.

Three rules stand above the rest.

- **Refuse, never guess.** The translator emits Dart only for the constructs this document lists.
  Anything else is an error that names the construct and its position, and no file is written.
- **A construct is supported once a golden case covers it.** A rule in this document without a
  case is a plan, not a promise. The section [Golden cases](#golden-cases) names the case for each
  group of rules.
- **Ghost code may use any type and any expression.** Lemmas, ghost functions, specifications and
  assertions are erased, and the subset limits compiled code only. The one thing the translator
  asks of ghost code is that it leaves nothing unproved; see
  [What must be proved](#what-must-be-proved).

The bar for the output is that a person would accept it in review, and that a Dart or Flutter app
can depend on it like on any package, on the web too: no FFI, no `dart:io`, and integers that are
exact within 53 bits.

## Contents

1. [The generated file](#the-generated-file)
2. [Names](#names)
3. [Public and private](#public-and-private)
4. [Types](#types)
5. [Datatypes](#datatypes)
6. [Bounded newtypes](#bounded-newtypes)
7. [Type synonyms](#type-synonyms)
8. [Functions and predicates](#functions-and-predicates)
9. [Function values](#function-values)
10. [if, let and the shape of a body](#if-let-and-the-shape-of-a-body)
11. [match](#match)
12. [Recursion and loops](#recursion-and-loops)
13. [Booleans and equality](#booleans-and-equality)
14. [Integers](#integers)
15. [Reals](#reals)
16. [Strings](#strings)
17. [Sequences, sets and maps](#sequences-sets-and-maps)
18. [Quantifiers and set comprehensions](#quantifiers-and-set-comprehensions)
19. [Tuples](#tuples)
20. [Type arguments](#type-arguments)
21. [Dot shorthands](#dot-shorthands)
22. [Erasure](#erasure)
23. [What must be proved](#what-must-be-proved)
24. [Doc comments](#doc-comments)
25. [Layout and parentheses](#layout-and-parentheses)
26. [Refusals](#refusals)
27. [Golden cases](#golden-cases)
28. [The runtime package](#the-runtime-package)
29. [What a Dart caller must know](#what-a-dart-caller-must-know)
30. [Deferred](#deferred)

## The generated file

One `dafny build` reads one `.dfy` file, with whatever it includes, and writes one `.dart` file.
Every module of the program lands in that one Dart library. Included files are verified in the same
run; see [What must be proved](#what-must-be-proved).

The file starts with this header.

```dart
// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings
```

- `Source` is the base name of the `.dfy` file given on the command line. It is never a path.
- `Translator` is the version of the translator and `Dafny` is the three-part version of Dafny.
- A file made with `--code-points` has the line `// Strings: code points` right after `Dafny`; see
  [With --code-points](#with---code-points). A file made without the option says nothing about it.
  The header has to say it, because the Dafny source does not show the choice.
- A file made with `--no-verify` has one more line after these:
  `// NOT VERIFIED: the proof was skipped with --no-verify`. `tool/generate.sh` fails when a file
  under `examples/` or `packages/` has it.
- There is no timestamp, no absolute path and no host name, so translating the same source twice
  gives the same bytes. CI regenerates every committed file and fails on a difference.
- The file is written in Dart 3.13: its classes have primary constructors and it uses dot
  shorthands. A package that holds it needs `sdk: ^3.13.0` or later in its `pubspec.yaml`.
- The `ignore_for_file` line is always the same. It names the one lint of
  `package:lints/recommended` that the output does not follow: the translator turns Dafny's string
  `+` into Dart's string `+` and does not rewrite it as interpolation. There are no further ignores.
  The output is otherwise clean under the memento house lints, as long as the Dafny does not ask for
  something they report:
  - a name in another style than Dart's: a type name that starts with a small letter, a field or
    variable name that starts with a capital, or any name with `_` between its words. The `_` that
    the translator appends to a [name Dart needs](#names) counts when the name starts with a
    capital, as in `Type_`;
  - a `+` between two string literals;
  - a private declaration that nothing uses: a function, a type, the class of a constructor or an
    enum value. For a datatype that is [only provided](#public-and-private) this covers its private
    constructor and the classes of its constructors too, and the getter of a field that every
    constructor has, when the Dafny reads that field only through `match`;
  - a default value that nothing uses: a parameter of a private function or constructor that no Dart
    call gives a value, also when the type of the constructor is used. The constructors of a datatype
    that is only provided are private;
  - the constructor `fromNullable` of a [marked datatype](#an-option-and-a-nullable-value) that is
    private, because no Dart caller can reach it;
  - angle brackets in a doc comment inside a `~~~` block or a link target `](<...>)`, which are kept
    as written; use a block with backticks.

After the header come, each followed by a blank line and each only when it applies:

1. The library doc comment and `library;`. It exists when one module is the only top-level
   declaration of the source file and that module has a doc comment.
2. `import 'package:dafny_values/dafny_values.dart';`. It exists when the file uses the runtime
   package: a sequence, a set, a map, a real, a string with `--code-points`, a division, a product
   that goes through `withoutNegativeZero`, or a bounded newtype whose range holds zero. An unused
   import would be an analyzer warning.
3. `export 'package:dafny_values/dafny_values.dart' show Rational, ValueMap, ValueSeq, ValueSet, ValueString;`,
   with only those of the five names that a public signature of the library uses, in this order. A
   caller can then write the types of the library's API without depending on the runtime package. See
   [What the library exports](#what-the-library-exports).
4. The declarations. Modules come in the order in which Dafny compiles them, which puts a module
   after the modules it imports. Inside a module the declarations keep their source order, types
   and functions interleaved as written.

`tool/translate.sh` runs `dart format` on the result. The golden cases are in `dart format` form,
so the translator does not need to break lines or indent. It does need to get right what the
formatter leaves alone; see [Layout and parentheses](#layout-and-parentheses).

## Names

Dart names follow Dart conventions, so that the output reads as Dart.

| Dafny | Dart | Example |
|---|---|---|
| function, predicate, in a module or in a datatype | lowerCamel | `BuildGraph` becomes `buildGraph` |
| datatype, newtype, type synonym, type parameter | unchanged | `Entry` stays `Entry` |
| constructor that becomes a class | unchanged | `Some` stays `Some` |
| constructor that becomes an enum value | lowerCamel | `Red` becomes `red`, written `.red` or `Light.red` |
| parameter, field, let variable, pattern variable, quantifier variable, lambda parameter | unchanged | `slug` stays `slug` |

**lowerCamel.** The leading run of uppercase letters is lowered. When that run is longer than one
letter and a lowercase letter follows it, the last letter of the run stays uppercase, because it
starts the next word. `ForceOf` becomes `forceOf`, `URLOf` becomes `urlOf`, `ID` becomes `id`, `X`
becomes `x`, and `IsHTTPS` becomes `isHTTPS`.

**Primes.** A `'` in a Dafny name becomes `Prime`: `names'` becomes `namesPrime`. A `?` in a name
is refused, and so is a name that starts with a digit, which Dafny allows for fields, constructors
and functions.

**Main.** A function whose Dart name would be `main` becomes `main_`. A Dart library with a
top-level `main` is a program, and the analyzer restricts its parameters.

**Names no type can have.** A type, a type parameter or the class of a constructor whose Dart name
would be one of these is refused:

- `get`, because Dart reads a field of type `get` as a getter;
- `main`, because a top-level `main` must be a function;
- `other`, `value`, `_value`, `values`, `hashCode`, `runtimeType`, `toString` and `noSuchMethod`,
  because generated classes declare or inherit these names, and there the member would hide the
  type. `_value` is what a private type `value` would be called.

The rule is the same for every kind of type, also where one of the names would do no harm. A
function, a field or a variable may have any of these names; the paragraphs around this one say
when it gets a `_`. An enum value named `values`, `index` or like one of the four members of every
object is refused, because every Dart enum has those already.

**Names Dart needs.** A name in the following set gets one `_` appended, so `Default` becomes the
enum value `default_` and a parameter `final` becomes `final_`.

- Dart's reserved words: `assert break case catch class const continue default do else enum
  extends false final finally for if in is new null rethrow return super switch this throw true
  try var void while with`.
- Dart's built-in identifiers and the contextual words that can confuse a reader or the parser:
  `abstract as covariant deferred dynamic export extension external factory Function implements
  import interface late library mixin operator part required set static typedef await yield when`.
  `get` is not among them: Dart takes it as an ordinary name for everything but a type.
- The names the generated code itself uses: `Object String BigInt bool int RangeError override
  ValueSeq ValueSet ValueMap Rational EuclideanInt EuclideanBigInt NegativeZeroInt`.
- With `--code-points` only, `ValueString`: a Dafny datatype `ValueString` is then `ValueString_`.
  Only then does the generated code use the name, for a string. Without the option the name stays,
  because a `_` there would rename a declaration for nothing.
- For the variable of a `forall` or `exists` only, the lowercase types of `dart:core` that are not
  in the lists above: `double num pragma`. It becomes the parameter of a closure, without a type in
  front of it, and `(num) => ...` reads as a parameter of type `num`. Every other variable has its
  type or `final` in front and keeps the name, a parameter of a [lambda](#function-values) included.
- For a datatype field only, the members every Dart object has: `hashCode runtimeType toString
  noSuchMethod`.

**Hidden fields.** A field of a datatype that is [only provided](#public-and-private) gets one `_`
in front of the name that the rules above give it: `kind` becomes `_kind`, and `final` becomes
`_final_`. The class of a constructor of such a datatype is named like a private declaration, `Circle` as
`_Circle`. The underscore is added after the other rules, so that the name without it is one Dart
takes: generated code passes a hidden `nameonly` field under that name.

**Local names and library names.** In Dafny a variable `edges` and a function `Edges` never meet.
In Dart both are `edges`, and the variable would hide the function. A parameter, let variable,
pattern variable, quantifier variable or lambda parameter whose Dart name equals the Dart name of a top-level
declaration of the library therefore gets one `_` appended.

```dafny
function Rows(row: string): seq<string> { [row] }
function FirstRow(rows: seq<seq<string>>): seq<string> { if |rows| == 0 then Rows("") else rows[0] }
```

```dart
ValueSeq<String> rows(String row) => ValueSeq<String>([row]);

ValueSeq<String> firstRow(ValueSeq<ValueSeq<String>> rows_) =>
    rows_.isEmpty ? rows('') : rows_[0];
```

The accumulator that the translator adds to a loop counts as a variable of its function with the
name `acc`, under this rule and the next two; see [The accumulator](#the-accumulator).

The variable `item` of a loop that walks a sequence is a fixed name too. A clash with it changes the
form of the loop and refuses nothing; see [A walk over a sequence](#a-walk-over-a-sequence).

**The mapping must be injective.** After these rules, two different declarations of the library with
the same Dart name are refused, and so are two different variables of one function with the same
Dart name. A variable with the name of a type parameter of its function is refused as well: it would
hide the type from the code below it. All top-level Dart names share one namespace, across modules:
functions, types and the constructors that become classes. Enum values and fields are checked within
their type. `Local` as a constructor of two datatypes is refused, because both would be `class
Local`. The constructors of a datatype that is only provided become classes even when none of them
has an argument, so two such datatypes with a constructor `Red` are refused as well.

**Methods.** A [function declared in a datatype](#functions-declared-in-a-datatype) is a member of a Dart
class, and a member hides a declaration of the library of the same name from the whole class. The final
Dart names are compared, underscores included, and static and instance functions are treated alike.
Refused are

- a method with the name of a field of any constructor of its datatype;
- a method with the name of a member every Dart object has, `hashCode runtimeType toString noSuchMethod`;
- two functions of one datatype with one Dart name, such as `GetOr` and `getOr`;
- on an enum, a method with the name of one of its values, or `values` or `index`;
- a method with the name of any top-level declaration of the library, whether or not a body uses that
  declaration;
- in a datatype with a compiled function, a field that the class with the methods declares, or an enum
  value, with the name of a top-level function. Such a field is one of a final class or a shared getter
  of a sealed class. An enum value with the name of a type is refused there too, and a field with one is
  refused everywhere;
- a top-level function named `hashCode` or `toString` next to a final class with methods, or `values`
  next to an enum with methods, because the class declares that member;
- a type parameter of a datatype, or of one of its functions, with the name of a method of the datatype,
  and a type parameter of a function with the name of one of its datatype.

A datatype without compiled functions has no body that could meet a hidden function, so there a field
may have the name of a top-level function. A parameter or a variable with the name of a field or a
method is no clash: the member is then written with `this.` in front. A variable with the name of a type
parameter of the datatype is refused like one with the name of a type parameter of its function. No
clash is settled by a rename, so that a Dart name can always be told from its Dafny name alone.

**The members of a marked datatype.** A datatype marked `{:dart_nullable}` has two members with fixed names,
`fromNullable` and `orNull`; see [An option and a nullable value](#an-option-and-a-nullable-value). The
translator never renames them, so whatever would meet one of them is refused:

- a field of the datatype;
- a function declared in the datatype;
- a type parameter of the datatype, because Dart does not let a class have a type parameter and a member
  or constructor of one name;
- a top-level declaration of the library, which is a function, a type or the class of a constructor: the
  member would hide it inside the class.

The final Dart names are compared. A function `OrNull` clashes when it is public, and does not when it is
private and becomes `_orNull`. The rule holds whether or not the datatype has functions, so that adding one
never makes an accepted name a refused one. On a datatype without the attribute, and in a library without a
marked datatype, both names are free.

**Shadowing.** A let variable, pattern variable, quantifier variable or lambda parameter with the name of
another variable in scope is refused. Dart does not allow two variables of one name in one block, and the
translator does not invent names.

Why: lowerCamel functions are what a Dart reader expects and what the analyzer's lints ask for.
Refusing collisions instead of numbering them keeps every Dart name predictable from its Dafny
name.

Cases: `naming`, `naming_main`, `naming_members`, `value_string_name`, `strings_code_points`, `datatype_recursive` (a pattern variable named
like a function), `loops_accumulator_name`, `quantifier_type_names`, `refuse_name_collision`, `refuse_shadowing`,
`refuse_field_digits`, `refuse_type_parameter_name`, `refuse_type_named_get`,
`refuse_type_named_main`, `refuse_type_named_other`, `refuse_type_named_value`,
`refuse_type_named_private_value`, `refuse_type_named_values`, `refuse_type_named_hash_code`,
`refuse_type_named_runtime_type`, `refuse_type_named_to_string`,
`refuse_type_named_no_such_method`, `refuse_accumulator_name`,
`exports_provides` (hidden fields), `refuse_hidden_class_collision`, `refuse_hidden_field_name`,
`datatype_methods`, `refuse_method_name_clash` and the cases whose names start with it,
`datatype_nullable` (names that stay free), and the cases whose names start with
`refuse_dart_nullable_field`, `refuse_dart_nullable_method`, `refuse_dart_nullable_type`,
`refuse_dart_nullable_function` and `refuse_dart_nullable_constructor`.

## Public and private

Hand-written Dart that calls the generated code is not verified. So the translator must know which
declarations Dart can reach, and those must be safe to call with any argument.

**Which declarations are public.** Dafny's own visibility decides.

- A module without an `export` declaration exports everything: all its declarations are public.
- A module with a default export set (the `export` without a name, or the one named after the
  module) makes public exactly what that set provides or reveals, including what it takes from the
  sets it extends. Everything else in the module is private.
- A module with only named export sets has no default export set, and all its declarations are
  private.

A private declaration gets a leading `_` in Dart: `Head` becomes `_head`, a datatype `Cursor`
becomes `_Cursor`. Dart then keeps it inside the library. Because the whole file is one library,
every module of the file can still use it.

A function declared in a datatype is named by the export set on its own, as `provides Stock.Count`, and
is private unless it is: to reveal the datatype does not export its functions. An exported one is public
also when the datatype is only provided, because the set names it.

**A datatype that is only provided shows its name and nothing inside it.** An export set that
`reveals` a datatype shows it whole. One that `provides` it shows the name alone, and Dart callers
can neither build a value, nor read a field, nor match on a constructor. They get values from the
functions of the library, hand them back, compare them with `==` and print them. One `reveals` is
enough: a datatype that the default export set or any set it extends reveals is public whole, also
when another of those sets only provides it.

```dafny
module Drawing {
  export provides Light, Shape, Graph, Start, Round, Build

  datatype Light = Red | Green
  datatype Shape = Circle(name: string) | Square(name: string, side: string)
  datatype Graph = Graph(nodes: seq<string>, nameonly final: bool)

  function Start(): Light { Red }
  function Round(name: string): Shape { Circle(name) }
  function Build(nodes: seq<string>): Graph { Graph(nodes, final := false) }
}
```

```dart
sealed class const Light();

final class const _Red() extends Light {
  // ...
}

sealed class const Shape() {
  String get _name;
}

final class const _Circle(@override final String _name) extends Shape {
  // ...
}

final class const Graph._(
  final ValueSeq<String> _nodes, {
  required final bool _final_,
}) {
  // ...
}

Light start() => const _Red();

Shape round(String name) => _Circle(name);

Graph build(ValueSeq<String> nodes) => Graph._(nodes, final_: false);
```

(`_Green` and `_Square` are like the classes shown.)

- With one constructor the class keeps its public name, and its constructor is the private `Graph._`.
- With several constructors the sealed class keeps its public name, and the class of each
  constructor is private.
- When no constructor has an argument the datatype gets that sealed shape too, also with a single
  constructor, and is never an enum.
- Every field is private; see [Names](#names) for its name.

Why the fields as well as the constructors: Dafny hides both from a module that imports a provided
type, and Dart then shows what Dafny shows. Why no enum: a Dart enum always shows its values, through
`values` and by name. `==`, `hashCode` and `toString` stay as they are, so a value still goes into a
collection, and `toString` still prints the fields.

This is a rule for datatypes. A newtype and a type synonym that are only provided are as public in
Dart as revealed ones.

**A public function must be total.** The translator refuses

- a `requires` clause on a public function, and
- a parameter of a public function whose type contains `nat`. "Contains" looks through type
  arguments, tuple components, type synonyms and the fields of the datatypes it meets, at any
  depth. A Dart caller could pass `BigInt.from(-1)` where the proof assumed `0 <= n`;
- with [`--code-points`](#with---code-points), a parameter of a public function whose type contains
  `char`, in the same sense. A `char` is an `int` in Dart, and a caller could pass one that is no
  Unicode scalar value, such as `-1` or `0xD800`, where the proof assumed one. Take a string, or make
  the function private. A string is allowed, because a `ValueString` holds only scalar values; and
- a function type anywhere in a parameter, because a closure written in Dart is not verified; see
  [Function values](#function-values).

A method is held to the same rules, and the value it is called on counts as a parameter. So a public
instance method on a datatype that contains `nat`, or `char` with `--code-points`, is refused, exactly where a public function with a
parameter of that datatype would be. A static method has no such value and is judged by its parameters
alone.

A bounded newtype is allowed in a public parameter. Its Dart type is made through a constructor
that checks the range; see [Bounded newtypes](#bounded-newtypes). A result type is restricted in one
way: it holds no function type, because no proof covers a call from Dart of a function that the library
returned.

A public datatype is allowed in a public parameter too. When it is revealed, a Dart caller can
build any value of the type, not only the ones the library's functions return, and a lemma about the
values that some function returns says nothing about a value built by hand. When it is only provided,
every value a caller has came from a function of the library. A public function that takes the
datatype must be total in both cases: Dafny proves nothing about which of its values a caller passes.

**A private function may have a precondition.** Its `requires` clause is erased like every other
specification. Every caller is Dafny code, and Dafny proved the precondition at each call.

```dafny
module Erasure {
  export provides HeadOr

  function Head(names: seq<string>): string
    requires |names| > 0
  { names[0] }

  function HeadOr(names: seq<string>, fallback: string): string {
    if |names| == 0 then fallback else Head(names)
  }
}
```

```dart
String _head(ValueSeq<String> names) => names[0];

String headOr(ValueSeq<String> names, String fallback) =>
    names.isEmpty ? fallback : _head(names);
```

An export set must be self-consistent, and Dafny checks that: the specification of a provided
function may only mention what the set exports. A postcondition that speaks of a private helper
therefore moves into a lemma. The translator emits a private declaration whether or not anything
uses it; Dart's analyzer reports an unused one, and the fix is to make it ghost.

Why export sets: they are Dafny's own statement of what a module offers, Dafny checks them, and
they also let an author keep total helpers out of the Dart API. Why refusal instead of a runtime
check: a function that is public and partial is a decision the author has to make, and a refusal
asks for it.

### What the library exports

The generated library exports a type of the runtime package when a public signature
uses it: the type of a parameter or the result type of a public function or method, the type of a field of a
public datatype, or the right side of a public type synonym. "Uses" looks through type arguments,
tuple components and type synonyms. `seq` counts for `ValueSeq`, `set` for `ValueSet`, `map`
for `ValueMap` and `real` for `Rational`. With `--code-points`, `string` counts for `ValueString`;
without it a string needs no export.

The hidden fields of a datatype that is only provided count too, because the datatype is public. The
line can then name a type that a caller meets nowhere else, and a name too many there does no harm.

```dafny
module Index {
  export
    reveals Entry
    provides Single, Distinct

  datatype Entry = Entry(slug: string, tags: seq<string>)
  function Single(entry: Entry): map<string, Entry> { map[entry.slug := entry] }
  function Slugs(entries: seq<Entry>): set<string> { set entry <- entries :: entry.slug }
  predicate Distinct(entries: seq<Entry>) { |Slugs(entries)| == |entries| }
}
```

```dart
import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueMap, ValueSeq;
```

`ValueSet` is not exported here, because only the private `_slugs` uses it. The extension methods
of the runtime package are never exported. A library without such a public signature has no
`export` line.

Cases: `erasure`, `modules`, `exports_extend`, `exports_provides`, `runtime_export`,
`runtime_export_code_points`, `reals`, `strings_code_points`, `datatype_methods`,
`refuse_public_requires`, `refuse_nat_parameter`, `refuse_public_method_requires`,
`refuse_public_method_nat_parameter`, `refuse_nat_receiver`, `refuse_code_points_char_parameter`.

## Types

| Dafny | Dart |
|---|---|
| `bool` | `bool` |
| `int`, `nat` | `BigInt` |
| `real` | `Rational`, an exact fraction |
| a bounded `newtype N` | `N`, an extension type over `int` |
| `char` | `int`, a Unicode scalar value, with `--code-points` only |
| `string`, `seq<char>` | `String`; with [`--code-points`](#with---code-points), `ValueString` |
| `seq<T>` | `ValueSeq<T>` |
| `set<T>` | `ValueSet<T>` |
| `map<K, V>` | `ValueMap<K, V>` |
| `(A, B)`, `(A, B, C)`, ... | the record `(A, B)`, `(A, B, C)`, ... |
| `datatype D<T>` | `D<T>`: an enum, a final class or a sealed class |
| `type S = T` | `S`, a typedef |
| `A -> B`, `A --> B` | `B Function(A)` |
| a type parameter `T` | `T` |

Every other type is refused: without `--code-points` a `char` outside `seq<char>`, bitvectors,
`ORDINAL`, `multiset`, `iset`, `imap`, arrays, classes, traits, the arrow `~>` with a `reads` clause, subset
types other than `nat`, abstract types, codatatypes and a newtype over `real`. A function type stands only in
the places that [Function values](#function-values) lists.

**`char` as a type argument.** Without `--code-points`, `char` is refused as a type argument too. With
the option it is one like any other, `Option<char>` being `Option<int>`, except for an element
parameter. A type parameter `T` of a function or a datatype is an *element parameter* when a
parameter type, the result type or a field type of that declaration contains

- `seq<T>`, or
- a datatype to which `T` itself is given as the argument of an element parameter.

"Contains" looks through type arguments, tuple components, collections, function types and type synonyms. Ghost
parameters and ghost fields do not count.

A function declared in a datatype has the type parameters of the datatype in its signature too, and is
judged by itself. With `function Listed(): seq<T>` in `Option<T>`, `Option<char>` is still compiled, and
only a call of `Listed` on one is refused.

```dafny
datatype Box<T> = Box(items: seq<T>)                  // T is an element parameter
datatype Shelf<T> = Bare | Stacked(box: Box<T>)       // and so it is here, through Box
function Head<T>(items: seq<T>, fallback: T): T { if |items| == 0 then fallback else items[0] }  // and here
datatype Option<T> = None | Some(value: T)            // here it is not
```

`char`, under any synonym, is refused as the type argument of an element parameter: `Box<char>`,
`Shelf<char>` and `Head(text, ' ')` on a string. Generic Dart holds a `seq<T>` as a `ValueSeq<T>`,
and a `seq<char>` is a `ValueString`, which is no `ValueSeq`. The translator does not convert between
the two, because a conversion copies the text and nothing in the Dafny would show it. Write the
function or the datatype for `string`. Every other type argument that holds a `char` is compiled: a
`seq<T>` with `string` or `(char, char)` for `T` is a `ValueSeq` of that type.

The body of a function does not count. A sequence of `T` that stays inside generic code is a
`ValueSeq<int>` from beginning to end when `T` is `char`, so it never meets a string.

Cases: `strings_inspect`, `refuse_char`, `refuse_code_points_char_type_argument`.

## Datatypes

Dafny compares datatype values by structure, so every class the translator emits has `==`,
`hashCode` and `toString` that follow its fields. All fields are `final` and all constructors are
`const`. A class declares its fields in its header, as the parameters of a primary constructor.
The shape depends on the constructors.

### All constructors without arguments: an enum

A datatype that has no type parameters and whose constructors all take no arguments becomes a Dart
`enum`. The values are the constructor names in lowerCamel, in declaration order.

```dafny
datatype Light = Red | Amber | Green
function Next(light: Light): Light {
  match light case Red => Green case Amber => Red case Green => Amber
}
predicate IsRed(light: Light) { light.Red? }
```

```dart
enum Light { red, amber, green }

Light next(Light light) => switch (light) {
  .red => .green,
  .amber => .red,
  .green => .amber,
};

bool isRed(Light light) => light == .red;
```

A value is written `.red` in a place that is already typed as the enum, and `Light.red` everywhere
else; [Dot shorthands](#dot-shorthands) lists the places. A discriminator `light.Red?` is
`light == .red`, or `light != .red` under a negation.

Why: an enum is what a Dart author would write, its equality is already structural, and a `switch`
over it is checked for exhaustiveness.

A datatype that is only provided is written as [a sealed class](#several-constructors-a-sealed-class)
instead, because an enum always shows its values; see [Public and private](#public-and-private).

### One constructor: a final class

A datatype with exactly one constructor becomes one `final class`, named after the **type**. The
constructor name disappears: construction, patterns and `toString` all use the type name, and the
discriminator is the constant `true`. As the condition of an `if` it would cut off a branch, so
there it is refused; see [What Dart knows already](#what-dart-knows-already).

```dafny
datatype Label = MkLabel(name: string, pinned: bool)
function Pin(item: Label): Label { MkLabel(item.name, true) }
```

```dart
final class const Label(final String name, final bool pinned) {
  @override
  bool operator ==(Object other) =>
      other is Label && other.name == name && other.pinned == pinned;

  @override
  int get hashCode => Object.hash(Label, name, pinned);

  @override
  String toString() => 'Label($name, $pinned)';
}

Label pin(Label item) => Label(item.name, true);
```

Why the type name: signatures mention the type, and a second name for the same class would be
noise. There is no sealed parent because there is nothing to seal.

### Several constructors: a sealed class

Any other datatype becomes a `sealed class` named after the type, with a `const` constructor
without parameters, and one `final class` per constructor that extends it.

```dafny
datatype Status = Accepted | Rejected | Superseded(successor: Target)
```

```dart
sealed class const Status();

final class const Accepted() extends Status {
  @override
  bool operator ==(Object other) => other is Accepted;

  @override
  int get hashCode => (Accepted).hashCode;

  @override
  String toString() => 'Accepted()';
}

final class const Superseded(final Target successor) extends Status {
  @override
  bool operator ==(Object other) =>
      other is Superseded && other.successor == successor;

  @override
  int get hashCode => Object.hash(Superseded, successor);

  @override
  String toString() => 'Superseded($successor)';
}
```

(`Rejected` is like `Accepted`.)

Why sealed classes: Dart checks a `switch` over a sealed class for exhaustiveness, which is what
keeps `match` honest after translation.

### The header and the members of a class

1. The header. For a final class it is `final class const C(...)`, followed by `extends D` under a
   sealed parent. For a datatype with one constructor that is
   [only provided](#public-and-private) the constructor is private, `final class const C._(...)`,
   with type parameters in front of the dot. The parameters are the fields, in Dafny's order, each
   `final`. A field that
   implements a shared getter (see below) has `@override` in front of `final`. A field is
   positional unless the Dafny makes it `nameonly` or gives it a default value; see
   [Parameters](#parameters). For a sealed parent the header is `sealed class const D()`.
2. For a sealed parent only: one abstract getter for each shared field.
3. `==`. It tests `other is C` and then compares every field with `==`, in order, joined by `&&`. A
   field named `other` is compared as `other.other == this.other`.
4. `hashCode`. It is `Object.hash(C, f1, f2, ...)`, and `(C).hashCode` when there are no fields.
5. `toString`. It is the Dart class name, then the fields in parentheses, in order and separated by
   `, `, whether or not the constructor names them. A class without fields prints as `C()`.
6. For a sealed parent of a [marked datatype](#an-option-and-a-nullable-value) only: `fromNullable` and
   `orNull`, after the shared getters.
7. The methods, last and in source order, on a final class that stands for the whole datatype and on a
   sealed parent; see [Functions declared in a datatype](#functions-declared-in-a-datatype).

The members have one blank line between them. A sealed parent without a shared field, without the two
members of a marked datatype and without a method has no body: its declaration ends after the header, as `sealed class const Status();` above.

`C` in `Object.hash` and in `toString` is the Dart class name without type arguments.

Every constructor field must have a name; a constructor with an unnamed field is refused. A
constructor with more than 19 compiled fields is refused, because `Object.hash` takes 20
arguments.

Why primary constructors: a field is then written once, with its type and its doc comment, where
the old form needed a constructor parameter and a field declaration for it.

### Generic datatypes

Type parameters carry over to the sealed class and to every subclass, including a subclass that
does not use them.

```dafny
datatype Option<T> = None | Some(value: T)
```

```dart
sealed class const Option<T>();

final class const None<T>() extends Option<T> {
  @override
  bool operator ==(Object other) => other is None<Object?>;

  @override
  int get hashCode => (None).hashCode;

  @override
  String toString() => 'None()';
}

final class const Some<T>(final T value) extends Option<T> {
  @override
  bool operator ==(Object other) =>
      other is Some<Object?> && other.value == value;

  @override
  int get hashCode => Object.hash(Some, value);

  @override
  String toString() => 'Some($value)';
}
```

In `==` the test is `other is C<Object?, ...>`, with `Object?` for every type parameter. Equality
then depends on the contents only and never on the type arguments an object was created with, so
it is symmetric. The hash uses the bare class name for the same reason. Variance marks and type
characteristics such as `(==)` are dropped. A datatype with type parameters is never an enum.

### Constructing

A constructor call is always written with the name of its class; there is no short form for it. It
lists its arguments in the order of the fields, each by position or by name as the header
declares it. A call to a constructor of a generic datatype names its type arguments; see
[Type arguments](#type-arguments). A constructor without arguments is called with `const` when its
type arguments contain no type parameter: `const Rejected()`, `const None<String>()`, but
`None<T>()` inside a function that is generic in `T`. The private
constructor of a datatype that is only provided is called as `C._(...)`, and as `C<A>._(...)` with type arguments.

### Fields

`e.f` is `e.f` in Dart when the field is there for certain:

- on a datatype with one constructor, and
- on a datatype with several constructors when **every** constructor has a field of that name.
  Dafny requires such fields to have one type. The sealed class then declares an abstract getter,
  and each subclass implements it with its field.

```dafny
datatype Target = Local(text: string) | Remote(register: string, text: string)
function TextOf(target: Target): string { target.text }
```

```dart
sealed class const Target() {
  String get text;
}

final class const Local(@override final String text) extends Target {
  // ...
}

final class const Remote(final String register, @override final String text)
    extends Target {
  // ...
}

String textOf(Target target) => target.text;
```

A field that only some constructors have is refused when read with a dot. Read it with `match`.
Dafny would accept `status.successor` after proving `status.Superseded?`; Dart has no such proof,
and the alternatives are a cast at every use or a getter that can fail.

### Discriminators

On a sealed class, `e.C?` is `e is C`, and `e is C<A>` with the type arguments of `e`'s type when
the datatype is generic. Under a negation it is `e is! C`. On an enum it is `e == .c`. On a
datatype with one constructor it is `true`.

### Functions declared in a datatype

A function or predicate that is declared in a datatype and is not ghost becomes a method of the Dart
class that stands for the datatype: of the enum, of the one final class, or of the sealed class. It is
written there once, and no subclass overrides it.

```dafny
datatype Result<T> = Ok(value: T) | Err(error: string) {
  /** The value, or [fallback] for an error. */
  function GetOr(fallback: T): T { match this case Ok(value) => value case Err(_) => fallback }

  static function Of<U>(value: T, note: U): (Result<T>, U) { (Ok(value), note) }
}

datatype Label = Label(name: string, pinned: bool) {
  predicate IsNamed(name: string) { this.name == name }

  function Title(): string { if pinned then "* " + name else name }

  function Headed(title: string): string { title + ": " + Title() }

  function Tagged(tag: string): string {
    if name == "" then tag
    else
      var name := name + " " + tag;
      name
  }

  static function Plain(name: string): Label { Label(name, false) }

  static function Blank(): Label { Plain("") }
}

function Paired(text: string, number: int): (Result<string>, int) { Result.Of(text, number) }
function ValueOr(result: Result<string>): string { result.GetOr("none") }
```

```dart
sealed class const Result<T>() {
  /// The value, or [fallback] for an error.
  T getOr(T fallback) => switch (this) {
    Ok(:final value) => value,
    Err() => fallback,
  };

  static (Result<T>, U) of<T, U>(T value, U note) => (Ok<T>(value), note);
}

final class const Label(final String name, final bool pinned) {
  // ...

  bool isNamed(String name) => this.name == name;

  String title() => pinned ? '* ' + name : name;

  String headed(String title) => title + ': ' + this.title();

  String tagged(String tag) {
    if (this.name == '') {
      return tag;
    }
    final String name = this.name + ' ' + tag;
    return name;
  }

  static Label plain(String name) => Label(name, false);

  static Label blank() => Label.plain('');
}

(Result<String>, BigInt) paired(String text, BigInt number) =>
    Result.of<String, BigInt>(text, number);

String valueOr(Result<String> result) => result.getOr('none');
```

(`Ok`, `Err` and the left-out members of `Label` are like those of the classes above.)

- **`this`** is `this`, and `match this` is `switch (this)`.
- **A field or a method of `this`** is written by its bare name, whether or not the Dafny writes `this`.
  It is `this.name` only where a parameter, a variable or a type parameter of the function with that Dart
  name is in scope. In scope means in scope in Dart, where a variable is in scope in its whole block, also
  in front of its declaration and in its own value: hence `this.name == ''` in `tagged`. The variable of a
  quantifier or a set comprehension counts inside it, a pattern variable in its case, and the
  accumulator of a loop in the whole function. The variable `item` of a for-in loop counts inside the
  loop, and a variable of the branch that follows the loop counts in the loop too. Everywhere else a `this.` would be noise, which the
  analyzer reports.
- **Calls.** An instance function is called on its value, `e.f(x)`, and on `this` as `f(x)` or
  `this.f(x)`. A static function is always called on its class, `D.f(x)`: also inside `D`, and where the
  Dafny calls it on a value, because Dart has no static call on a value.
- **Type parameters.** Those of the datatype are in scope in an instance method, and a call names only
  the method's own type arguments. In a static method Dart does not have the type parameters of the
  class in scope. So a static function of a generic datatype declares them again, all of them and in
  their order, ahead of its own, and every call passes them: `Result.of<String, BigInt>(...)`.
- **Visibility.** The export set decides for each function by its own name, and a public one must be
  total, for the value it is called on as well; see [Public and private](#public-and-private). A method of
  a datatype that is only provided reads the hidden fields, as `_names`.
- **Recursion.** A method whose recursive calls are all tail calls on `this` becomes a loop. One that calls
  itself on another value, such as `rest.Length()`, stays recursive; see
  [Which functions become loops](#which-functions-become-loops).
- **Ghost members** are erased, as in a module.

What a method cannot be named is under [Names](#names). A method with statements is refused in a
datatype as in a module, and so is a constant. The datatype itself stays usable, and so do its other
members. The members of a newtype are refused with the newtype.

Why the author decides: a query over a `Result` reads better in Dart as `result.getOr('')` than as a
switch at every call, but whether a type offers that is a choice about its API. The Dafny states it by
where the function stands, as it states which parameters have names. The translator never turns a function
of the module into a method.

### An option and a nullable value

An option written in Dafny is a sealed class in Dart, and hand-written Dart holds nullable values. An
author who wants the conversions between the two marks the datatype with `{:dart_nullable}`, in front of its
name. The class then has two more members: a factory constructor `fromNullable` from a nullable value, and a
getter `orNull` to one.

```dafny
datatype {:dart_nullable} Option<T> = None | Some(value: T)

datatype {:dart_nullable} Legacy = Known(nameonly id: string) | Unknown(ghost reason: string)
```

```dart
sealed class const Option<T>() {
  /// Returns [None] for null, and a [Some] of any other value.
  factory Option.fromNullable(T? value) =>
      value == null ? None<T>() : Some<T>(value);

  /// The value of a [Some], or null for [None].
  T? get orNull => switch (this) {
    None() => null,
    Some(:final value) => value,
  };
}

sealed class const Legacy() {
  /// Returns [Unknown] for null, and a [Known] of any other value.
  factory Legacy.fromNullable(String? value) =>
      value == null ? const Unknown() : Known(id: value);

  /// The value of a [Known], or null for [Unknown].
  String? get orNull => switch (this) {
    Known(:final id) => id,
    Unknown() => null,
  };
}
```

(The classes of the constructors are as without the attribute.)

- **The shape.** The datatype has exactly two constructors, one without a compiled field and one with
  exactly one. Their names and their order are free, and a ghost field does not count. Any other shape is
  refused, and so is an argument of the attribute.
- **The type stays a sealed class.** Signatures still say `Option<T>` and never `T?`. An option of an
  option would lose a value as a nullable type: `Some(None)` and `None` would both be null.
- **Generated code never calls the two members.** They are for Dart callers. On a private datatype no
  caller can reach them.
- **A datatype that is [only provided](#public-and-private) is refused.** Its export set hides how a value
  is built, and `fromNullable` would hand that to every caller. Reveal the datatype or leave the attribute
  out.
- **The names are fixed.** What cannot have them is under [Names](#names).

Why a mark by the author: a datatype of this shape can mean something other than a value that may be
missing, and the translator does not guess what a datatype is for. Why the translator writes the members:
Dafny has no null for these types, so no function written in Dafny can convert to one. The two are the
only members that the Dafny does not declare.

Cases: `datatype_enum`, `datatype_record`, `datatype_sealed`, `datatype_generic`,
`datatype_recursive`, `datatype_methods`, `datatype_nullable`, `ghost_members`, `exports_provides`, `probe`,
`named_parameters`, `default_parameters`, `refuse_partial_field`, `refuse_nat_receiver`,
`refuse_method_name_clash`, `refuse_datatype_constant`, `refuse_datatype_method`,
`refuse_datatype_function_by_method`, `refuse_dart_nullable_shape`, `refuse_dart_nullable_argument`,
`refuse_dart_nullable_provided`.

## Bounded newtypes

A `newtype` over `int` whose constraint is a range within ±(2^53−1) becomes a Dart **extension
type** over `int`.

```dafny
/** A whole percentage, which may be negative. */
newtype Rate = r: int | -100 <= r < 101
```

```dart
/// A whole percentage, which may be negative.
extension type const Rate._(int _value) implements int {
  /// Creates a [Rate] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `-100 <= value <= 100`.
  factory(int value) {
    if (value >= -100 && value <= 100) {
      return Rate._(value.withoutNegativeZero);
    }
    throw RangeError.range(value, -100, 100, 'value');
  }
}
```

The doc comment on the constructor is generated, with the type name and the inclusive bounds
filled in.

- At run time a `Rate` is an `int`. An extension type costs nothing, on the VM and on the web.
- `implements int` makes a `Rate` usable wherever Dart wants an `int`: it compares, prints and
  does arithmetic as one.
- The public constructor checks the range. It is the only way for hand-written Dart to make a
  `Rate`, short of a cast or a dynamic call.
- The check says what is in range and throws for the rest. On JavaScript an `int` that overflows
  becomes an infinity, and the difference of two infinities is NaN. Every comparison with NaN is
  false, so NaN throws as well. `RangeError.checkValueInInterval` would let it through, because it
  asks whether a value is below or above the range.
- When the range holds zero, the public constructor also turns JavaScript's negative zero into a
  plain zero, with `withoutNegativeZero` from the runtime package; see
  [Negative zero](#negative-zero). A negative zero is within such a range, so the check alone would
  let it in. When the range does not hold zero the check rejects it, and the constructor returns
  `Page._(value)`.
- The private constructor `Rate._` does not check. Only generated code calls it, for values that
  Dafny proved to be in range. It is `const`, so that a literal of the newtype can be the default
  value of a parameter.

Why an extension type and not plain `int` or a typedef: a public function must be safe for every
argument a Dart caller can pass. With a plain `int` the caller could pass `-1000`, and the proof
behind the function would no longer describe what runs. The alternative would be to refuse every
bounded newtype in a public signature, which would leave Dart's `int` out of every API.

**Reading the constraint.** The translator accepts `newtype N = x: int | C` where `C` bounds `x`
below and above:

- `lo <= x < hi`, `lo <= x <= hi`, `lo < x < hi` or `lo < x <= hi`, written as a chain or as two
  comparisons joined by `&&`, and
- `lo` and `hi` are integer literals, in decimal or hexadecimal, with or without `_` and with or
  without a minus sign.

It works out the inclusive range and requires `-9007199254740991 <= lo <= hi <= 9007199254740991`.
A `witness` clause is ghost and ignored. Everything else is refused: another base type, a
constraint of another shape, bounds that are not literals, a range that is too wide, and a newtype
with members.

Why 2^53−1: compiled to JavaScript, a Dart `int` is a double, and that is the largest magnitude
below which every integer is exact. Dafny checks every intermediate result of newtype arithmetic
against the range, so native arithmetic never leaves it.

Cases: `integers_bounded`, `probe`, `match_patterns`, `lengths`, `docs` (a `witness` clause, and
a range without zero), `refuse_newtype_constraint`, `refuse_newtype_wide`.

## Type synonyms

`type S = T` without type parameters becomes `typedef S = T;`. Signatures and fields keep the
synonym where the author wrote it.

```dafny
type Slug = string
type Path = seq<Slug>
```

```dart
typedef Slug = String;

typedef Path = ValueSeq<Slug>;
```

Cases: `modules`, `docs`.

## Functions and predicates

A function or predicate that is not ghost and has an expression body becomes a top-level Dart
function, or a method when it is
[declared in a datatype](#functions-declared-in-a-datatype); this section holds for both. A predicate returns `bool`. Parameters keep their order and names. Type parameters carry
over; type characteristics are dropped. A named result (`function F(): (r: int)`) is just its
type. A function that Dafny classifies as tail recursive becomes a loop, and other recursion is
ordinary Dart recursion; see [Recursion and loops](#recursion-and-loops).

```dafny
function GetOr<T>(option: Option<T>, fallback: T): T {
  match option case None => fallback case Some(value) => value
}
```

```dart
T getOr<T>(Option<T> option, T fallback) => switch (option) {
  None() => fallback,
  Some(:final value) => value,
};
```

### Parameters

The Dafny says which parameters a caller names and which it may leave out, and the Dart follows.
The same table holds for the parameters of a function and for the fields of a constructor, where
each parameter is `final` as well.

| Dafny | Dart | In a signature |
|---|---|---|
| `x: T` | positional | `T x` |
| `x: T := d` | optional positional | `[T x = d]` |
| `nameonly x: T` | required named | `{required T x}` |
| `nameonly x: T := d` | optional named | `{T x = d}` |

The translator never names a parameter or makes it optional on its own. Ghost parameters are
erased first, and the rules below speak of the ones that remain.

```dafny
datatype Kind = Obsoletes | Updates
datatype Edge = Edge(source: string, target: string, kind: Kind := Updates)
datatype Note = Note(text: string, nameonly kind: Kind := Obsoletes, nameonly pinned: bool)
function Describe(edge: Edge, separator: string := " -> "): string {
  edge.source + separator + edge.target
}
function Plain(edge: Edge): string { Describe(edge) }
function Flagged(text: string): Note { Note(text, pinned := true) }
```

```dart
final class const Edge(
  final String source,
  final String target, [
  final Kind kind = .updates,
]) {
  // ...
}

final class const Note(
  final String text, {
  final Kind kind = .obsoletes,
  required final bool pinned,
}) {
  // ...
}

String describe(Edge edge, [String separator = ' -> ']) =>
    edge.source + separator + edge.target;

String plain(Edge edge) => describe(edge, ' -> ');

Note flagged(String text) => Note(text, kind: .obsoletes, pinned: true);
```

**Private constructors.** The constructors of a datatype that is [only provided](#public-and-private)
keep the form that the Dafny declares, and the same refusals hold for them. A hidden field that is
`nameonly` is declared under its private name and passed under its public one: `nameonly kind: Kind` is
`required final Kind _kind`, and a call says `kind: value`. Dart allows a private name there because
the parameter declares a field. Only generated code makes these calls. The form is kept so that one
rule holds for every parameter.

**Order.** Dart wants the required positional parameters first, then either the optional
positional ones or the named ones. Dafny already puts nothing but `nameonly` parameters and
parameters with a default value after a `nameonly` parameter. The translator refuses the two
shapes that Dafny accepts and Dart does not:

- a positional parameter without a default value after a positional parameter that has one, and
- a positional parameter with a default value in a function or constructor that also has a
  `nameonly` parameter. Make it `nameonly` too.

**Default values.** Dart needs a constant. A default value must be one of

- `true` or `false`,
- a string literal,
- an integer literal of a bounded newtype, written `const N._(5)`,
- a constructor of an enum, written `.updates`,
- an empty sequence, set or map whose type, with type synonyms expanded, contains no type parameter,
  written `const .empty()`; `[]` of type `string` is the empty string literal `''`,
- a constructor call of another datatype whose arguments are themselves on this list and whose
  type arguments contain no type parameter, written with `const` in front:
  `const None<Kind>()`, `const Mode(true, .updates)`. An empty collection inside it has no `const`
  of its own: `const Box<String>(.empty())`.

Every other default value is refused: a literal of type `int` or `nat`, because a `BigInt` is no
Dart constant; a literal of type `real`, because a `Rational` is none; a collection with elements,
because the runtime collections have no constant for one;
an empty one whose type contains a type parameter, at any depth, because a Dart constant cannot have
a type parameter among its type arguments; for the same reason a constructor call with a type
parameter among its type arguments; a tuple; another parameter; a function call; and an operator.

With `--code-points` no default value may be a string or hold one, the empty string included, because
a `ValueString` is no Dart constant; see [With --code-points](#with---code-points). A character
literal is no default value either, with the option too: the list above is closed, and it is not on it.

**Calls.** A call lists the compiled arguments in the order of the parameters, also when the Dafny
names them in another order: `Join(second := "y", first := "x")` is `join('x', 'y')`. An argument
for a named parameter is `name: value`. Generated code passes every argument: where a Dafny call
leaves an argument to its default, the Dart call has the default value written out, as in `plain`
and `flagged` above. Only hand-written Dart leaves arguments out. A call to a generic function
names its type arguments: `getOr<String>(found, '')`.

Why only what the Dafny says: whether a caller should name an argument is a decision about the
API, and `nameonly` is how a Dafny author states it.

Refused: a function without a body, a function by method, a `reads` clause, a function that belongs to a
newtype, a method, and a module-level `const`.

Declarations outside any module are in Dafny's default module and translate like any other.
Imports produce nothing, opened or renamed, because everything is in one library; `Slugs.Join(x)`
is `join(x)`.

Cases: every case with `expected.dart`; `strings` has no module; `modules` has two; `imports`,
`includes`, `arguments`, `named_parameters`, `default_parameters`,
`exports_provides`, `refuse_default_order`,
`refuse_default_mixed`, `refuse_default_constant`, `refuse_field_defaults`,
`refuse_default_type_parameter`, `refuse_default_type_parameter_synonym`,
`refuse_field_default_type_parameter`, `refuse_real_default`, `refuse_real_field_default`,
`defaults_code_points`, `refuse_code_points_default`, `refuse_code_points_empty_default`,
`refuse_code_points_field_default`, `refuse_code_points_default_constant`,
`refuse_code_points_char_default`.

## Function values

A lambda, a call of a function value and a named function used as a value are compiled, for use
inside the generated library. **No function crosses the public surface, in either direction.**

```dafny
module FunctionValues {
  export provides Doubled, Total, Capped, Added

  function Map<A, B>(f: A -> B, s: seq<A>): seq<B> {
    if |s| == 0 then [] else [f(s[0])] + Map(f, s[1..])
  }
  function Fold<A, B>(f: (B, A) -> B, start: B, s: seq<A>): B {
    if |s| == 0 then start else Fold(f, f(start, s[0]), s[1..])
  }
  function Add(a: int, b: int): int { a + b }
  function Adder(n: int): int -> int { (x: int) => x + n }

  function Doubled(s: seq<int>): seq<int> { var twice := (x: int) => 2 * x; Map(twice, s) }
  function Total(s: seq<int>): int { Fold(Add, 0, s) }
  function Capped(s: seq<int>): seq<int> {
    Map((x: int) => (var square := x * x; if square > 100 then 100 else square), s)
  }
  function Added(n: int, x: int): int { Adder(n)(x) }
}
```

```dart
ValueSeq<B> _map<A, B>(B Function(A) f, ValueSeq<A> s) {
  ValueSeq<B> acc = .empty();
  for (final item in s) {
    acc += ValueSeq<B>([f(item)]);
  }
  return acc;
}

B _fold<A, B>(B Function(B, A) f, B start, ValueSeq<A> s) {
  for (final item in s) {
    start = f(start, item);
  }
  return start;
}

BigInt _add(BigInt a, BigInt b) => a + b;

BigInt Function(BigInt) _adder(BigInt n) =>
    (BigInt x) => x + n;

ValueSeq<BigInt> doubled(ValueSeq<BigInt> s) {
  BigInt twice(BigInt x) => BigInt.two * x;
  return _map<BigInt, BigInt>(twice, s);
}

BigInt total(ValueSeq<BigInt> s) => _fold<BigInt, BigInt>(_add, BigInt.zero, s);

ValueSeq<BigInt> capped(ValueSeq<BigInt> s) => _map<BigInt, BigInt>((BigInt x) {
  final BigInt square = x * x;
  if (square > BigInt.from(100)) {
    return BigInt.from(100);
  }
  return square;
}, s);

BigInt added(BigInt n, BigInt x) => _adder(n)(x);
```

**The type.** A total arrow `A -> B` and a partial arrow `A --> B` are the same Dart type,
`B Function(A)`. Every parameter type is written: `(A, B) -> C` is `C Function(A, B)` and `() -> A` is
`A Function()`. A function type inside another one is nested: `(int -> int) -> int` is
`BigInt Function(BigInt Function(BigInt))`, and `A -> (B -> C)` is `C Function(B) Function(A)`.

**Where a function type may stand.**

- the type of a parameter or the result type of a private function,
- the type of a `let` variable that is no part of a tuple pattern,
- the type of a parameter of a lambda,
- the right side of a type synonym, and
- a parameter or the result of another function type that stands in one of these places, at any depth.

Private is what the [default export set](#public-and-private) does not make callable from Dart. A
synonym is judged as the type it stands for, at the place where it is used, so it opens no place that is
closed. Everywhere else a function type is refused:

- **In a parameter of a public function, at any depth.** A closure written in Dart is not verified. It
  can throw, not return, or answer differently for the same argument, and the proofs assume none of that.
- **In the result of a public function, at any depth, a total arrow included.** No proof covers a call
  from Dart, so a precondition that was erased, or a `nat`, a `char` or a function among the parameters,
  would go unchecked. One rule for every arrow needs no look at which one it is.
- **In a field of a datatype, a component of a tuple, or an element, key or value of a collection.**
  These are compared by content, and a function has only identity.
- **As a type argument, written or inferred, of a function or a datatype.** Generic code may keep
  a value of its type parameter in a field or a collection. `Map` above is no such case: the
  function type stands in its own signature.
- **The arrow `~>`, wherever it is written.** Its functions may read the heap.
- **In any other place**, the scrutinee of a `match` among them. The reason names the places above.

**A lambda** `(x: A, y: B) => e` is `(A x, B y) => e`. The types of its parameters are always written,
also when the Dafny leaves them to inference. When its body [needs statements](#if-let-and-the-shape-of-a-body)
the lambda has a block, `(A x) { ... }`, and returns its value. Its parameters follow the rules for variables
in [Names](#names), the refusal of a name that is in scope included. With their type in front of them,
`double`, `num` and `pragma` keep their names.

**A lambda bound by a `let`** is a local function with the name of the variable, `twice` above. That is
how a Dart author writes it, and the analyzer reports a variable that holds a function literal. Any other
function bound by a `let` is a final: `final BigInt Function(BigInt) f = _increment;`.

**A call** `f(a)` of a function value is `f(a)`. What is called is parenthesized unless it is in the tightest
group; see [Layout and parentheses](#layout-and-parentheses).

**A named function as a value** is its Dart name, with its [type arguments](#type-arguments) when it has type
parameters: `_single<BigInt>`. An instance function of a datatype has its value in front, `scale._of`, and a
static one its class, `_Scale._same<BigInt>`. With `--code-points`, `char` is refused as such a type
argument where a call would refuse it; see [Types](#types). A function with a `nameonly` parameter is refused as a
value: the positional type of a function value cannot name the parameter, and the translator writes no
wrapper of its own. Write the lambda in the Dafny, `x => Scale(x, factor := 3)`. Parameters with a default value
by position are fine, because Dart accepts such a function where all parameters are positional.

**Preconditions are erased.** Dafny proved the precondition of a lambda or of a partial arrow at every
call, and every call is in verified Dafny, because no function value reaches hand-written Dart. A variable
that only the precondition reads is not used. A lambda with a `reads` clause is refused, also when it reads
nothing.

A function that calls a function value becomes a loop like any other, and has no note about recursion for
that call. A lambda in the body can keep its function recursive; see
[What stays recursive](#what-stays-recursive).

Cases: `function_values`, `refuse_lambda`, `refuse_function_result`, `refuse_function_field`,
`refuse_function_tuple`, `refuse_function_collection`, `refuse_function_type_argument`,
`refuse_function_reads`, `refuse_function_nameonly`, `refuse_function_match`, `refuse_lambda_parameter_name`,
`refuse_code_points_char_function_value`.

## if, let and the shape of a body

Dart has no `let` expression. A Dafny `var x := e; body` therefore becomes a `final` declaration,
which is a statement, and a function whose body needs statements gets a block body.

**Which bodies need a block.** Call an expression *plain* when it is not a `let`, an `if` or a
`match`. An expression *needs statements* when it is

- a `let`, or
- an `if` with a branch that is not plain, or
- a `match` with a case body that needs statements, or
- a tail call of a function that becomes a loop, alone or with the operand of an accumulator; see
  [Recursion and loops](#recursion-and-loops).

A function whose body does not need statements is one expression: `=> e;`. Inside it an `if` is a
conditional expression and a `match` is a `switch` expression.

```dafny
function Pick(first: string, second: string, wantFirst: bool): string {
  if wantFirst then first else second
}
```

```dart
String pick(String first, String second, bool wantFirst) =>
    wantFirst ? first : second;
```

A function whose body needs statements gets a block. The translator walks the body from the top;
call that the *statement position*. The body of a [lambda](#function-values) is walked in the same way and
has a statement position of its own.

- A `let` in statement position becomes one `final` per variable, in order, each with its type
  written out. The body of the `let` follows in statement position. A `let` of a lambda becomes a local
  function instead, because the analyzer reports a variable that holds one.
- An `if` in statement position becomes `if (c) { ... }` with the `then` branch inside the braces
  in statement position. The `else` branch follows after the closing brace, in statement position,
  with no `else` keyword. A chain of `else if` so becomes a run of early returns, or in a loop of
  branches that end in `return` or `continue`.
- A `match` in statement position becomes a `switch` statement when it needs statements, each case
  body in statement position. Otherwise it is returned as a `switch` expression.
- A tail call in statement position becomes an assignment to the parameters; see
  [The loop](#the-loop).
- Anything else in statement position is `return e;`.

```dafny
function Describe(names: seq<string>): string {
  if |names| == 0 then "nobody"
  else
    var first := names[0];
    var rest := names[1..];
    if |rest| == 0 then first else first + " and others"
}
```

```dart
String describe(ValueSeq<String> names) {
  if (names.isEmpty) {
    return 'nobody';
  }
  final String first = names[0];
  final ValueSeq<String> rest = names.sublist(1);
  if (rest.isEmpty) {
    return first;
  }
  return first + ' and others';
}
```

Once a body is a block, every `if` in statement position is a statement, so a body never mixes the
two styles at its top level.

**Everywhere else is expression position**: an argument, an operand, an element of a literal, a
condition, the right-hand side of a `let`, the body of a quantifier. There an `if` is `c ? a : b`,
a `match` is a `switch` expression, and a `let` is **refused**. The author moves the `let` to the
start of the function, branch or case, or gives the inner expression its own function.

**More about let.**

- `var a, b := e1, e2;` becomes two declarations in order.
- `var (a, b) := e;` on a tuple becomes `final (A a, B b) = e;`. A component that the compiled
  body never uses is `_`.
- The declared type of a `final` is the Dafny type of the variable, with synonyms expanded. The
  type is written out so that Dart never infers a narrower one, such as `Some<int>` for a variable
  that Dafny types as `Option<int>`.
- A `let` whose variables the compiled body never uses is dropped, right-hand side included. This
  happens when the variable is used only by assertions.
- A `ghost var` is dropped; see [Erasure](#erasure).
- Let-such-that (`var x :| P; body`) is refused, and so is a `let` with a constructor pattern.

Why refuse a `let` in expression position: the faithful Dart is either a closure that is called on
the spot or a one-case `switch`, and a reviewer would send both back. Hoisting the `let` is not
safe in general, because Dafny's `&&`, `||`, `==>` and `if` evaluate one side only when the other
allows it.

Cases: `let_if`, `tuples`, `erasure`, `refuse_let_in_expression`, `refuse_let_such_that`.

## match

`match` becomes `switch` with patterns. In expression form each case is `pattern => e,`. In
statement form each case is `case pattern:` followed by its statements.

| Dafny pattern | Dart pattern |
|---|---|
| a constructor of a sealed class, `Some(x)` | an object pattern, `Some(value: final x)` |
| the same, variable named like the field, `Some(value)` | `Some(:final value)` |
| a constructor with nothing bound, `Some(_)` or `None` | `Some()`, `None()` |
| a constructor of an enum, `Red` | `.red`, or `Light.red` where the short form is not used; see [Dot shorthands](#dot-shorthands) |
| the constructor of a one-constructor datatype | an object pattern on the class |
| a literal `true`, `"text"`, or an integer of a bounded newtype | the same literal |
| a character `'{'`, with [`--code-points`](#with---code-points) | `0x7B /* { */`, as the literal is written elsewhere |
| `_` | `_` |
| a variable `x` | `final x`, or `_` when the compiled body never uses it |
| a tuple `(p, q)` | a record pattern `(p, q)` |
| alternatives `p \| q` | `p \|\| q` |

Patterns nest the same way in both languages. An object pattern names only the fields that bind a
variable or carry a pattern that can fail; a wildcard field and an unused variable are left out.
Patterns never carry type arguments.

```dafny
function Summary(reading: Reading): string {
  match reading
  case Missing => "missing"
  case Measured(0) => "off"
  case Measured(_) => "on"
  case Named("main", Red) => "main is red"
  case Named(name, Red) => name
  case Named(_, _) => "fine"
}
```

```dart
String summary(Reading reading) => switch (reading) {
  Missing() => 'missing',
  Measured(level: 0) => 'off',
  Measured() => 'on',
  Named(name: 'main', light: .red) => 'main is red',
  Named(:final name, light: .red) => name,
  Named() => 'fine',
};
```

A tuple scrutinee needs its own parentheses: `match (a, b)` is `switch ((a, b))`.

**Exhaustiveness.** The translator never adds a `default` or a `_` that the Dafny does not have.
Dart checks every `switch` expression again, and every `switch` statement over a sealed class, an
enum, `bool` or a record of those. So a translator bug that drops a case fails to compile instead of
failing at run time. Two things need care.

A `switch` statement over any other type, such as a one-constructor datatype or a tuple with a
string in it, does not count as complete in Dart even when its cases are. The function would not
compile. A `match` that becomes such a statement is refused, unless its last case covers everything
by itself: `case _`, a variable, or a pattern of those such as `case Row(name, _)`. Otherwise move the
case bodies that need a `let` into functions, which makes the `match` a `switch` expression.

Literals never make a `match` complete, except `true` with `false`. A `match` on a character, as one on
a bounded newtype or a string, needs a wildcard or a variable for the rest, because to Dart a
character is any `int`.

Dafny accepts a `match` that leaves a constructor out when it can prove the constructor
cannot occur. Dart cannot know that, so such a `match` is refused, with the missing constructor in
the message.

**Arguments.** A constructor with fields needs its arguments in a pattern. Dafny accepts `case Some`
for `Some(value)`, and the translator refuses it: write `case Some(_)`.

**Ghost fields.** A pattern for a ghost field may be `_` or a variable, and it leaves no trace.
Any other pattern there is refused, at any depth: the field does not exist when the program runs,
so the case would match whatever the field holds. Dafny 4.11.0 accepts such a pattern in compiled
code, and its own C# backend then takes the wrong case.

**Refused patterns.** A literal of type `int` or `nat`: Dart has no constant `BigInt`, so the
literal cannot be a pattern. Compare with `if`, or match on a bounded newtype.

Cases: `match_patterns`, `strings_inspect`, `datatype_generic` and `datatype_recursive` (nested
patterns), `tuples`, `let_if` and `match_statements` (statement form), `ghost_field_patterns`,
`refuse_missing_case`, `refuse_code_points_char_pattern`, `refuse_int_literal_pattern`,
`refuse_ghost_field_pattern`,
`refuse_ghost_field_constructor`, `refuse_match_statement_record`, `refuse_match_statement_tuple`,
`refuse_bare_constructor_pattern`.

### What Dart knows already

After `option is Some<T>`, Dart gives the variable `option` the type `Some<T>`. A `None()` case is then
dead code to the analyzer, and a `switch` statement no longer counts as complete. The translator
follows what Dart learns and refuses

- a `match` on a value whose constructor Dart knows: a variable after `option.Some?`, a variable
  inside a case of an outer `match` on it, a constructor call as in `match Some(x)`, or a call of a
  lambda where it stands that returns one, as in `match ((x: int) => Some(x))(n)`: a function literal in Dart
  names no result type, so Dart infers it from what the lambda returns;
- a discriminator that Dart knows to be true, as the second one in `o.Some? && (b || o.Some?)`;
- an `==` or `!=` between values of two constructors that Dart knows to be different;
- a condition that is always the same, in an `if` or in front of `&&`, `||` or `==>`, when it cuts
  code off.

Dart learns from a discriminator through `if`, `&&`, `||`, `==>`, `!`, the conditions of a
comprehension and a `var` that holds the test. A failed test teaches it nothing, so
`if o.None? then ... else match o ...` is accepted. In a loop the same rules hold within one step;
a tail call ends the step. These rules refuse nothing about `s[0]` in a loop: where they would apply
to the loop variable `item`, the loop keeps the while form; see
[A walk over a sequence](#a-walk-over-a-sequence).

A hidden field of a variable counts like the variable, and so does a hidden field of that field: Dart
gives a private final field the type that a test found, and never a public one. So after
`panel.lamp.On?` on a datatype that is only provided, a `match` on `panel.lamp` is refused. A `match`
on `panel` itself is refused there when a pattern tests the field or binds it to a variable that is
used, because Dart gives the field its narrower type inside the pattern too.

A hidden field of `this` counts in the same way, written `lamp` or `this.lamp`. `this` itself does not:
Dart never gives it a narrower type, so in a method a `match this` after `Ok?` is accepted.

Use one `match` instead of the test. Where the test has to stay, a new variable starts afresh:

```dafny
if !option.Some? then "none"
else
  var again := option;
  match again
  case None => "none"
  case Some(text) => text
```

Cases: `match_known_constructor`, `match_hidden_field`, `refuse_match_after_test`, `refuse_match_known_paths`,
`refuse_match_after_field_test`, `refuse_known_discriminator`, `refuse_unrelated_equality`,
`refuse_constant_condition`.

## Recursion and loops

Dart has no tail calls. Every call takes a stack frame, so a function that calls itself once for
each element of a long sequence ends in a `StackOverflowError`. Dafny's resolver works out, for
every compiled function, whether its recursive calls are tail calls. The translator takes that
verdict as it is and turns such a function into a loop.

### Which functions become loops

A function becomes a loop when

- Dafny classifies it as *tail recursive*, or as *auto-accumulator tail recursive* with one of the
  operators and result types in the table under [Accumulators](#accumulators),
- every recursive call passes the function's own type parameters as its type arguments. For a static
  function of a generic datatype these include the type parameters of the datatype,
- every recursive call of an instance function of a datatype is on `this`. A loop assigns the parameters,
  and `this` cannot be assigned. Dafny's verdict does not look at the value a function is called on, and
- no lambda in the body calls the function or mentions a parameter that a recursive call changes. A Dart
  closure captures the variable and not its value, so a lambda that is kept would read the value of a later
  step.

Every other recursive function stays recursive in Dart; see
[What stays recursive](#what-stays-recursive).

Dafny's rule, in short: a tail call is a call of the function to itself that is the whole body, or
that stands where the body ends: as the body of a `let`, a branch of an `if` or a case of a
`match`. A call that is the right side of a `var`, an argument, or an operand of `&&`, `||` or
`==>` is not a tail call. One operand is allowed around the call; that is the accumulator form.
`dafny verify --show-hints` prints the verdict for each function, and `{:tailrecursion false}` on
a function keeps it recursive.

### The loop

```dafny
function Number(names: seq<string>, next: Small, numbers: map<string, Small>): Option<map<string, Small>> {
  if |names| == 0 then Some(numbers)
  else
    var name := names[0];
    if name in numbers || next == 1000000 then None
    else Number(names[1..], next + 1, numbers[name := next])
}
```

```dart
Option<ValueMap<String, Small>> number(
  ValueSeq<String> names,
  Small next,
  ValueMap<String, Small> numbers,
) {
  for (final item in names) {
    final String name = item;
    if (numbers.containsKey(name) || next == 1_000_000) {
      return const None<ValueMap<String, Small>>();
    }
    (next, numbers) = (Small._(next + 1), numbers.withEntry(name, next));
  }
  return Some<ValueMap<String, Small>>(numbers);
}
```

- **The body** of the function is `while (true) { ... }`, unless the loop is a
  [walk over a sequence](#a-walk-over-a-sequence). A walk, such as the one above, is a for-in loop
  over the sequence and then the `return` of the empty branch. In both forms there is nothing else,
  apart from the accumulator in front of the loop when there is one. Inside the loop the Dafny body,
  or in a walk the branch for one element, is translated in statement position, as
  [if, let and the shape of a body](#if-let-and-the-shape-of-a-body) describes. A tail call needs
  statements, so an `if` or a `match` that leads to one is a statement. A branch without a call is
  `return e;`. A `final` is declared inside the loop, once for each step.
- **A tail call** becomes an assignment to the parameters, the new values in the order of the
  parameters. With one parameter to change it is `p = e;`. With several it is one assignment of a
  record, `(p, q) = (e1, e2);`. Dart computes the whole right side before it assigns anything, so
  every new value is computed from the values of the current step: above,
  `numbers.withEntry(name, next)` reads `next` before it is counted up. The translator never
  splits the assignment into one statement per parameter, and it adds no temporary variables.
- **A parameter that the call passes on unchanged**, written as the parameter itself, is left out
  on both sides. A ghost parameter is no part of the loop. A call that changes no parameter leaves
  no assignment.
- **`continue;`** follows the assignment, except when the assignment is the last statement of the
  loop body, where the loop goes round by itself.
- **The new values are written in full**, by the rules for any other expression. Dot shorthands
  are not used on the right side of the assignment.
- **A named or optional parameter** is assigned like any other.

Arithmetic, division and evaluation order inside each expression are what they are outside a loop.

```dafny
function AfterDashes(names: seq<string>, found: string): string {
  if |names| == 0 then found
  else if names[0] == "--" then AfterDashes(names[1..], "")
  else if found == "" then AfterDashes(names[1..], names[0])
  else AfterDashes(names[1..], found)
}
```

```dart
String afterDashes(ValueSeq<String> names, String found) {
  for (final item in names) {
    if (item == '--') {
      found = '';
      continue;
    }
    if (found == '') {
      found = item;
      continue;
    }
  }
  return found;
}
```

A `match` with a tail call in a case is a `switch` statement, under the rules of [match](#match).
This loop is no walk over a sequence, so it has the while form.

```dart
T bottom<T>(Stack<T> stack, T fallback) {
  while (true) {
    switch (stack) {
      case Empty():
        return fallback;
      case Push(:final top, :final rest):
        (stack, fallback) = (rest, top);
        continue;
    }
  }
}
```

### A walk over a sequence

A loop that does nothing with a sequence but read its first element and pass on the rest is
written as a for-in loop.

```dafny
predicate Has(names: seq<string>, wanted: string) {
  if |names| == 0 then false
  else if names[0] == wanted then true
  else Has(names[1..], wanted)
}

function HowMany<T>(values: seq<T>): nat {
  if |values| == 0 then 0 else 1 + HowMany(values[1..])
}
```

```dart
bool has(ValueSeq<String> names, String wanted) {
  for (final item in names) {
    if (item == wanted) {
      return true;
    }
  }
  return false;
}

BigInt howMany<T>(ValueSeq<T> values) {
  BigInt acc = BigInt.zero;
  for (final _ in values) {
    acc += BigInt.one;
  }
  return acc;
}
```

A loop is a walk over the parameter `s` when all of these hold:

- `s` is a compiled parameter of a sequence type, and not a string.
- The body is an `if` whose test is that `s` is empty or is not empty.
  The test is one the translator writes as `isEmpty` or `isNotEmpty`: a comparison of `|s|` with
  0 or 1, or the negation of one.
- The empty branch has no recursive call and does not mention `s`.
- The other branch uses `s` only as its first element or to pass on the rest in a recursive call.
  The first element is `s[0]`, the rest is `s[1..]`, and every recursive call passes the rest for
  `s`. The branch need not read `s[0]`.
- No compiled variable has the Dart name `item`, not even one that nothing reads.
  A compiled variable is a parameter or the variable of a `let`, a pattern, a quantifier, a
  comprehension or a lambda. It counts also when the loop variable would be `_`.
- No type parameter of the function, or of the datatype it is declared in, and no top-level declaration
  has the Dart name `item`. A field or a method of `this` with the name does not matter: the loop reads
  it as `this.item`.
- The analyzer has nothing to report once the first element is the variable `item`.
  The rules of [What Dart knows already](#what-dart-knows-already) decide this, read as if `s[0]`
  were a variable. A hidden field of `s[0]` counts then too, and a public one does not.

Only compiled code counts.
A ghost variable, a `var` that is dropped because only the proof uses it, an erased proof step and
the argument for a ghost parameter have no effect on the form, whatever they say about `s`.

Every other loop keeps the while form.

In the for-in loop, `s[0]` is written `item`. `s` is not assigned; the other parameters are, as in
any loop. The loop variable is `_` when no compiled code of the step reads `s[0]`, because the
analyzer reports a variable that nothing uses.

The last condition is there because Dart learns the constructor of a variable from a test, and
never that of `options[0]`. With `item`, the `None()` case below would be dead code:

```dafny
function HeadText(options: seq<Option<string>>): string {
  if |options| == 0 then ""
  else if options[0].Some? then
    (match options[0]
     case None => ""
     case Some(text) => text)
  else HeadText(options[1..])
}
```

```dart
String headText(ValueSeq<Option<String>> options) {
  while (true) {
    if (options.isEmpty) {
      return '';
    }
    if (options[0] is Some<String>) {
      return switch (options[0]) {
        None() => '',
        Some(value: final text) => text,
      };
    }
    options = options.sublist(1);
  }
}
```

A clash with `item` keeps the while form and is never a refusal.
The while form is correct Dart and has no such variable, so there is nothing to rename. The name is
fixed, as `acc` is: making `value` from `values` would be a guess at English.

Why the result is the same:

- The for-in loop visits the same elements in the same order as the while form.
  The while form reads each of them as `s[0]`.
- A branch without a call returns from inside the loop, in both forms.
- The empty branch runs after the last element, with the parameters as the last step left them.
  The while form computes it at the same point, when `s` is empty.
- No inner variable can hide `item`.
  That is what the conditions on the name are for.

### Accumulators

Dafny also accepts one operand around the recursive call, as in `values[0] + Sum(values[1..])`,
when the operator allows the operands to be collected on the way down. The loop collects them in
a variable `acc`. In the table, `F(...)` is the recursive call, `E` is the other operand, which
holds no recursive call, and `B` is a branch without a recursive call.

| Dafny | Result type | In front of the loop | For `E` | For `B` |
|---|---|---|---|---|
| `E + F(...)` or `F(...) + E` | `int`, `nat` | `BigInt acc = BigInt.zero;` | `acc += E;` | `return acc + B;` |
| `F(...) - E` | `int`, `nat` | `BigInt acc = BigInt.zero;` | `acc += E;` | `return B - acc;` |
| `E * F(...)` or `F(...) * E` | `int`, `nat` | `BigInt acc = BigInt.one;` | `acc *= E;` | `return acc * B;` |
| `E + F(...)` | `seq<T>` | `ValueSeq<T> acc = .empty();` | `acc += E;` | `return acc + B;` |
| `F(...) + E` | `seq<T>` | `ValueSeq<T> acc = .empty();` | `acc = E + acc;` | `return B + acc;` |
| `E + F(...)` | `string` | `String acc = '';` | `acc += E;` | `return acc + B;` |
| `F(...) + E` | `string` | `String acc = '';` | `acc = E + acc;` | `return B + acc;` |
| either of the two | `string` with `--code-points` | `ValueString acc = .empty();` | as for `string` | as for `string` |
| `E + F(...)`, the call on the right of every union | `set<T>` | `ValueSet<T> acc = .empty();` | `acc = acc.union(E);` | `return acc.union(B);` |
| `F(...) - E` | `set<T>` | `ValueSet<T> acc = .empty();` | `acc = acc.union(E);` | `return B.difference(acc);` |

```dafny
function From(edges: seq<Edge>, source: string): seq<Edge> {
  if |edges| == 0 then []
  else if edges[0].source == source then [edges[0]] + From(edges[1..], source)
  else From(edges[1..], source)
}
```

```dart
ValueSeq<Edge> from(ValueSeq<Edge> edges, String source) {
  ValueSeq<Edge> acc = .empty();
  for (final item in edges) {
    if (item.source == source) {
      acc += ValueSeq<Edge>([item]);
      continue;
    }
  }
  return acc;
}
```

- The accumulator is declared with the result type of the function, as the signature writes it.
- The statement for `E` comes first, and then the other operand in statement position. That
  operand is the recursive call, or an `if`, a `match` or a `let` that leads to recursive calls.
  `E` therefore reads the parameters of the current step.
- A branch `B` that is the literal the accumulator starts from returns the accumulator alone:
  `return acc;` for `0` under `+`, for `1` under `*`, for `[]`, for `""` and for `{}` under `+`.
  Under `-` the return is always `return B - acc;`, and on sets `return B.difference(acc);`.
- In a walk, the `return` for `B` stands after the for-in loop when `B` is the empty branch, as
  above. For any other `B` it stands inside the loop.
- For sequences and strings the two forms keep the order of the elements: with the call on the
  right the accumulator grows at its end, and with the call on the left it grows at its start.
- Both loops over a set iterate as the recursion does: a union keeps the order of first appearance,
  and a difference keeps the order of `B`.
- A function may have the call on the left of `+` or `*` in one branch and on the right in
  another when its result is an integer. Dafny does not accept that for sequences and strings. It
  does for a union of sets, and such a function stays recursive.

The loop adds and multiplies in another order than the recursion does: the recursion works from
the last operand back, the loop from the first one on. For `BigInt`, for sequences and for strings
the result is the same, because these operations are exact and associative, and `+` and `*` on
integers do not depend on the order of their operands. For sets it is the same in content and in
order: a union is associative, and removing elements one operand after the other gives what
removing their union gives. The loop also evaluates `E` before the new arguments where Dafny, for a
call on the left, would evaluate it after the call returns. Compiled expressions have no effects,
and Dafny proved that none of them fails, so no program can tell.

#### The accumulator

The accumulator is a variable of its function with the name `acc`, and the rules of
[Names](#names) hold for it. It is `acc_` when the library has a top-level declaration with the
Dart name `acc`. A function that needs an accumulator and has a parameter or another variable
with the same Dart name is refused; rename the variable.

### What stays recursive

- A function that Dafny does not classify as tail recursive: a recursive call bound by a `var`,
  under `&&` or `||`, as an argument, or two recursive calls in one expression. Rewriting
  `a || F(x)` as `if a then true else F(x)` makes the call a tail call.
- A function with a recursive call in a `var` that the translator drops because only the proof uses
  it. Dafny's verdict counts that call, although the Dart then holds nothing but a tail call. Write
  `ghost var`: a call in a ghost variable does not count, and the function becomes a loop.
- A function marked `{:tailrecursion false}`.
- An accumulator whose result is a bounded newtype. The loop would add in another order than the
  recursion, Dafny proved the range only for the intermediate results of the recursion, and a
  Dart `int` is exact only within ±(2^53−1) on the web.
- A union of sets with the call on the left, as in `F(...) + E`, also when another union of the
  function has the call on the right. A loop that keeps the order would add everything collected so
  far again at every step, where the recursion adds one element.
- An accumulator whose result is a `real`. Deferred. A plain tail call that carries a `real` is a
  loop.
- A function with a recursive call at other type arguments than its own type parameters, those of the
  datatype included for a static function declared in one.
- A method with a recursive call on another value than `this`, such as `rest.Length()`.
- Functions that call each other. Dafny does not classify them.
- A function with a lambda that mentions, at any depth, a parameter that some recursive call changes: one
  for which a call passes anything but that same parameter. This is judged on the Dafny, before the form of
  the loop, so the sequence of a [walk](#a-walk-over-a-sequence) counts too, also when the lambda reads
  only `s[0]`. One rule for every form is easier to foresee than one for each. To get the loop back, bind the
  element first: with `var first := s[0];` and `first` in the lambda, the variable is a new one in each
  step.
- A function that calls itself inside a lambda. That call runs when the lambda is called, so it is no step
  of a loop.

A function whose Dart body calls the function itself says so. The translator adds one fixed
paragraph at the end of its doc comment, or as its doc comment when it has none:

```dart
/// Whether every one of [names] is [wanted].
///
/// Recursive: a large input can overflow the stack.
bool all(ValueSeq<String> names, String wanted) =>
    names.isEmpty || names[0] == wanted && all(names.sublist(1), wanted);
```

The line is on the function that calls itself, public or private, and not on its callers.
Functions that only call each other in a cycle do not get it.

### Quantifiers in a loop

A quantifier inside a loop reads the parameters as they are in its own step, also when it is part
of a new value. The closures the translator writes are the arguments of `every` and `any`. Both
call the closure before they return and do not keep it, so no closure runs after the assignment
that follows it. A set comprehension is a collection `for` and no closure. So a quantifier does not keep a
function recursive, as a lambda can. A quantifier inside a lambda is part of that lambda: it runs when the
lambda is called, and a parameter it mentions counts.

```dafny
predicate Chained(groups: seq<set<string>>, previous: set<string>, holds: bool) {
  if |groups| == 0 then holds
  else Chained(groups[1..], groups[0], holds && exists name <- groups[0] :: name in previous)
}
```

```dart
bool chained(
  ValueSeq<ValueSet<String>> groups,
  ValueSet<String> previous,
  bool holds,
) {
  for (final item in groups) {
    (previous, holds) = (
      item,
      holds && item.any((name) => previous.contains(name)),
    );
  }
  return holds;
}
```

Why loops with reassigned parameters, where a loop is no walk over a sequence: it is the form a
Dart author writes for a tail call, it needs no names beyond the function's own, and the record
assignment states in one line that the new values belong together.

Cases: `loops`, `loops_accumulators`, `loops_concat`, `loops_set_accumulators`, `loops_closures`,
`loops_accumulator_name`, `loops_for_in`, `loops_for_in_name`, `recursion_kept`,
`datatype_recursive`, `datatype_methods`, `modules`, `named_parameters`, `shorthands`,
`refuse_accumulator_name`.

## Booleans and equality

| Dafny | Dart |
|---|---|
| `true`, `false` | `true`, `false` |
| `a && b`, `a \|\| b` | `a && b`, `a \|\| b` |
| `!a` | `!a` |
| `a ==> b` | `!a \|\| b` |
| `a <== b` | `!b \|\| a` |
| `a <==> b` | `a == b` |
| `a == b`, `a != b` | `a == b`, `a != b` |

Dafny evaluates the right side of `==>` only when the left side holds, and the left side of `<==`
only when the right side holds. The Dart keeps both orders, which matters when the guarded side
indexes a sequence.

A negation the translator writes goes through the same rule as one the author wrote. Negating
`!a` gives `a`. Negating a length test or a discriminator gives the opposite test and not a `!` in
front: `|s| > 0 ==> P` is `s.isEmpty || P`.

`==` and `!=` are Dart's `==` and `!=` on every type. That is correct because every type the
translator emits or uses has structural equality: `bool`, `int`, `BigInt`, `String`, enums,
records, the generated classes, `Rational` and the three runtime collections.

Between two different bounded newtypes the left side is written `a.toInt()`, because Dart's analyzer
reports an equality of two unrelated extension types.

Cases: `booleans`, `inequality`, `newtype_ranges`.

## Integers

There are two kinds of integer, and a Dafny author chooses between them by the type they write.

### Bounded newtypes: native int

A literal, and the result of arithmetic, is wrapped once with the unchecked private constructor.
The operands inside are used as the `int`s they are.

| Dafny, with `a`, `b` of newtype `N` | Dart |
|---|---|
| `7` | `N._(7)` |
| `-a` | `N._(0 - a)`; see [Negative zero](#negative-zero) |
| `a + b`, `a - b` | `N._(a + b)`, `N._(a - b)` |
| `a * b` | `N._(a * b)`, or `N._((a * b).withoutNegativeZero)` |
| `a / b` | `N._(a.euclideanDiv(b))` |
| `a % b` | `N._(a % b)` |
| `a * b + 1` | `N._(a * b + 1)`: one wrapper for the whole arithmetic expression |
| `a < b`, `a == 0` | `a < b`, `a == 0`: comparisons need no wrapper |
| `a` passed on, stored or returned | `a` |

Inside arithmetic and comparisons, a literal is a bare Dart literal and a conversion from another
bounded newtype is its operand unchanged. So `(a as Cents) * (b as Cents) + 1` is
`Cents._(a * b + 1)`.

A decimal literal of five or more digits has `_` between its groups of three digits, counted from
the right, wherever the translator writes it as a Dart integer: `1_000_000`,
`-9_007_199_254_740_991`. This goes for the bounds in the doc comment of a newtype's constructor
too. A shorter literal has none, and the digits inside `BigInt.parse('...')` have none.

#### Negative zero

Compiled to JavaScript, a Dart `int` is a double, and `-a` for a zero `a` and `0 * -5` are `-0.0`.
That equals `0`, so Dafny code cannot tell, but its `toString()` is `-0.0`, it `isNegative`, and
`compareTo` puts it below `0`. The generated code never makes one, and none comes in through the
public constructor of a bounded newtype.

- A negation is written `0 - a`, which is a plain zero for a zero `a`.
- A result that may be a negative zero because of a product goes through `withoutNegativeZero` from
  the runtime package. A product needs it unless the range of the newtype has no negative values or
  one factor is a positive literal. A sum needs it only when both sides do, and a difference only
  when its left side does, so `a * b + 1` stays as it is.
- The same goes for a product that is converted. `(a * b) as char` is `(a * b).withoutNegativeZero`,
  and `((a * b) as int) as N` and `((a * b) as char) as N` are both
  `N._((a * b).withoutNegativeZero)`. The conversions between a product and the newtype or `char` it
  ends as leave no trace in the Dart, so the call stands where the result becomes one of the two.
- The public constructor of a bounded newtype whose range holds zero passes its argument through
  `withoutNegativeZero`; see [Bounded newtypes](#bounded-newtypes).

Adding `0` would read better and does not work: the compiler to JavaScript removes it.

### int and nat: BigInt

| Dafny | Dart |
|---|---|
| `0`, `1`, `2` | `BigInt.zero`, `BigInt.one`, `BigInt.two` |
| another literal within ±(2^53−1), such as `12`, `-5` or `9007199254740991` | `BigInt.from(12)`, `BigInt.from(-5)`, `BigInt.from(9_007_199_254_740_991)` |
| a literal beyond that | `BigInt.parse('18446744073709551616')`, in decimal |
| `-a`, `a + b`, `a - b`, `a * b` | the same operators |
| `a / b` | `a.euclideanDiv(b)` |
| `a % b` | `a % b` |
| `a < b`, `a <= b`, `a > b`, `a >= b`, `a == b`, `a != b` | the same operators |

A minus sign in front of a literal is part of the literal. No integer literal in the generated
code ever exceeds 2^53−1, because a larger one is not exact when Dart compiles to JavaScript.

`nat` is `BigInt` as well. Its constraint is a proof matter and is erased, which is why a public
function may not take one; see [Public and private](#public-and-private).

### Division and remainder

Dafny's `/` and `%` are Euclidean: `a == (a / b) * b + a % b` with `0 <= a % b < |b|`.

- Dart's `%` already is the Euclidean remainder, for `int` and for `BigInt`, so `%` stays `%`.
- Dart's `~/` rounds toward zero: `-7 ~/ 2` is `-3`, and Dafny's `-7 / 2` is `-4`. Division
  therefore calls `euclideanDiv` from the runtime package, an extension method on `int` and on
  `BigInt`.

Dafny proves the divisor is not zero.

### Lengths, and other integers that stay native

`|c|` has type `int` in Dafny, so in general it is `BigInt.from(c.length)`. Most lengths are only
compared, used as an index or converted, and for those the translator stays in native integers.

An `int`-typed expression is *small* when it is

- an *atom*: an integer literal of magnitude at most 2^31−1, or the cardinality `|c|` of a
  sequence, set or map; or
- `atom + atom` or `atom - atom`; or
- `x as int` where `x` has a bounded newtype type, or is a `char`.

The *native form* of a small expression is the same expression on Dart `int`s: the literal,
`c.length`, their sum or difference, or `x`. It cannot overflow: no collection has anywhere near
2^52 elements, on any platform.

The translator uses the native form in four places.

| Where | Dafny | Dart |
|---|---|---|
| a comparison whose two sides are both small | `\|a\| == \|b\|`, `\|s\| <= 3`, `i as int < \|s\|` | `a.length == b.length`, `s.length <= 3`, `i < s.length` |
| an index or a slice bound | `s[\|s\| - 1]`, `s[..\|s\| - 1]` | `s[s.length - 1]`, `s.sublist(0, s.length - 1)` |
| a conversion to a bounded newtype | `\|s\| as Count` | `Count._(s.length)` |
| any other use of a small expression that is not a literal | `\|a\| + \|b\|` as a value | `BigInt.from(a.length + b.length)` |

An `int`-typed index or slice bound that is not small is converted at the last moment:
`s[i]` is `s[i.toInt()]` and `s[i + 1..]` is `s.sublist((i + BigInt.one).toInt())`. That is exact
because Dafny proved the index is within the sequence. An index of a bounded newtype type is used
as it is.

A comparison of a length with `0` or `1` reads as an emptiness test. Dart's lints ask for that,
and it is what a reviewer would write.

| Dafny, and the same with the sides swapped | Dart |
|---|---|
| `\|c\| == 0`, `\|c\| <= 0`, `\|c\| < 1` | `c.isEmpty` |
| `\|c\| != 0`, `\|c\| > 0`, `\|c\| >= 1` | `c.isNotEmpty` |

### Conversions

| Dafny | Dart |
|---|---|
| `x as int`, `x` of a bounded newtype | `BigInt.from(x)`, or `x` where the native form is used |
| `n as N`, `n` of type `int` | `N._(n.toInt())`, or `N._(` native form `)` when `n` is small |
| `x as M`, `x` of another bounded newtype | `M._(x)`, or `x` inside arithmetic and comparisons |
| between `int` and `nat` | nothing |
| `n as real`, `n` of type `int` | `Rational.fromBigInt(n)` |
| `x as real`, `x` of a bounded newtype | `Rational.fromInt(x)` |
| `r as int`, `r` of type `real` | `r.toBigInt()` |
| `r as N`, `r` of type `real` | `N._(r.toBigInt().toInt())` |
| `c as int`, `c` of type `char` | `BigInt.from(c)`, or `c` where the native form is used |
| `c as N` | `N._(c)`, or `c` inside arithmetic and comparisons |
| `n as char`, `n` of type `int` | `n.toInt()`, or the native form when `n` is small |
| `x as char`, `x` of a bounded newtype | `x`; a product goes through `withoutNegativeZero` |
| `c as real` | `Rational.fromInt(c)` |
| `r as char`, `r` of type `real` | `r.toBigInt().toInt()` |

The rows with `char` need [`--code-points`](#with---code-points). A `char` converts as a bounded
newtype does and has no wrapper, because its Dart type is `int` itself.

Dafny proves that every conversion to a newtype or to `char` is in range, so none of them checks. It
also proves that a `real` converted to an integer is whole; `r.Floor` is the way to round. A length
converted to `real` is an `int` like any other: `|s| as real` is
`Rational.fromBigInt(BigInt.from(s.length))`. Every other conversion, and every type test with `is`,
is refused.

Cases: `integers_bounded`, `integers_big`, `lengths`, `negative_zero`, `newtype_ranges`, `reals`,
`strings_inspect`.

## Reals

A real is exact, and so is its Dart. Dafny's `real` becomes `Rational` from the runtime package, a
fraction of two `BigInt`s, and nothing in the generated code rounds.

| Dafny, with `a`, `b` of type `real` | Dart |
|---|---|
| `1.5`, `2.0` | `Rational(BigInt.from(3), BigInt.two)`, `Rational(BigInt.two, BigInt.one)` |
| `-0.25` | `Rational(BigInt.from(-1), BigInt.from(4))` |
| `-a`, `a + b`, `a - b`, `a * b`, `a / b` | the same operators |
| `a < b`, `a <= b`, `a > b`, `a >= b`, `a == b`, `a != b` | the same operators |
| `a.Floor` | `a.floor()`, a `BigInt`: the largest integer that is not above `a` |

A literal is written in lowest terms, and each of its two parts as a literal of type `int` is; see
[int and nat](#int-and-nat-bigint). A minus sign in front of a literal is part of the literal. Dafny
proves that no divisor is zero. The conversions to and from the integers are under
[Conversions](#conversions).

```dafny
function ThirdTimesThree(x: real): real
  ensures ThirdTimesThree(x) == x
{
  x / 3.0 * 3.0
}
```

```dart
Rational thirdTimesThree(Rational x) =>
    x /
    Rational(BigInt.from(3), BigInt.one) *
    Rational(BigInt.from(3), BigInt.one);
```

Why a fraction and not a `double`: a `double` rounds, and the Dart would then compute something the
proof did not cover. The function above is proved to return its argument, and with doubles there are
arguments for which such code does not. The cost is that the two integers can grow with every
operation, and a long computation gets slower with them.

A parameter of a public function may be a `real`, where it may not be a `nat`. Every `Rational` that
a Dart caller can build is a real number, while a `BigInt` can be below zero and so be no `nat`.

Refused:

- a newtype over `real`. A bounded newtype exists to give a native `int`, and a constraint on a
  `real` would be invisible to Dart;
- a `real` as the default value of a parameter or a field, and a `real` literal as a `match` pattern.
  Dart needs a constant in both places, and a `Rational` is none. Compare with `if`.

Cases: `reals`, `refuse_real_newtype`, `refuse_real_default`, `refuse_real_field_default`,
`refuse_real_literal_pattern`, `refuse_real_type_name`.

## Strings

A Dafny `string` is a Dart `String`.

Supported: literals, `==`, `!=`, concatenation with `+`, and a string literal as a `match` pattern.
The empty display `[]` of type `string` is `''`. Concatenation is allowed because it means the same
in both languages: joining two sequences of Unicode scalar values and joining their UTF-16 encodings
give the same string.

Refused: `|s|`, `s[i]`, slices, `c in s`, and the prefix comparisons `<` and `<=`. Dafny counts
Unicode scalar values and Dart counts UTF-16 code units, so a length or an index would mean
different things. `char` is refused for the same reason. All of this is refused in a library without
the option `--code-points`; [with it](#with---code-points) a string counts as Dafny does, and
everything in this paragraph is compiled. The translator needs Dafny's default `--unicode-char` setting.

**Literals.** The translator takes the value of the literal, after Dafny's own escapes and
whatever the form (ordinary or verbatim `@"..."`), and writes it again as a single-quoted Dart
string:

| Character | Written as |
|---|---|
| `\` | `\\` |
| `'` | `\'` |
| `$` | `\$` |
| line feed, carriage return, tab | `\n`, `\r`, `\t` |
| any other character below U+0020, and U+007F | `\u{H}`, uppercase hexadecimal, no padding |
| any other ASCII character, `"` included | itself |
| any character above U+007F | `\u{H}`, uppercase hexadecimal, no padding |

```dafny
function Dollar(): string { "cost: $5 ${total}" }
function Escaped(): string { "caf\U{E9} \U{1F600}" }
function Verbatim(): string { @"a ""quoted"" \n" }
```

```dart
String dollar() => 'cost: \$5 \${total}';

String escaped() => 'caf\u{E9} \u{1F600}';

String verbatim() => 'a "quoted" \\n';
```

Why escape everything outside ASCII: a string literal in the generated file is plain ASCII whatever the
source holds, so a diff never hides a look-alike or an invisible character in it. Doc comments keep
visible characters as they are; see [Doc comments](#doc-comments). The cost is that text in
other scripts is unreadable in the Dart; it stays readable in the Dafny.

### With --code-points

`tool/translate.sh in.dfy out/stem --code-points` translates a library with its strings as sequences
of Unicode scalar values. Every Dafny `string` is then a `ValueString` of the runtime package, whose
elements are the characters that Dafny counts. The option may stand before or after options of Dafny.
It is not one of them: the script takes it out and hands it to the translator as an argument of its
plugin, `--plugin DafnyDart.dll,code-points`. An argument that the translator does not know stops
the run, because a misspelled one would otherwise give the other library without a word.

The option holds for every module of the library, so the translator never converts between the two
kinds of string. The [header](#the-generated-file) says that it is on.

| Dafny | Dart |
|---|---|
| `"accepted"` | `ValueString('accepted')`, with the escapes of the table above |
| `""`, and `[]` of type `string` | `.empty()` where the place gives the type, `ValueString.empty()` elsewhere; see [Dot shorthands](#dot-shorthands) |
| `s == t`, `s != t`, `s + t` | `s == t`, `s != t`, `s + t` |

```dafny
predicate IsAccepted(status: string) { status == "accepted" }
predicate IsEmpty(text: string) { text == "" }
function Join(a: string, b: string): string { a + "/" + b }
function Same(text: string): string { text + "" }
```

```dart
bool isAccepted(ValueString status) => status == ValueString('accepted');

bool isEmpty(ValueString text) => text == .empty();

ValueString join(ValueString a, ValueString b) => a + ValueString('/') + b;

ValueString same(ValueString text) => text + ValueString.empty();
```

Two things that are accepted without the option are refused with it, because Dart needs a constant
there and a `ValueString` is none:

- a string literal as a `match` pattern; compare with `if`;
- a string as the default value of a parameter or a field, also inside a constructor call. The empty
  string is refused like any other, written `""` or `[]`. Leave the default out.

The option changes nothing for a default value of another type, one that is a sequence of strings
among them.

**Taking a string apart.** A `ValueString` counts what Dafny counts, so a string can be measured, indexed
and cut:

| Dafny | Dart |
|---|---|
| `\|s\|` | `s.length`; see [Lengths](#lengths-and-other-integers-that-stay-native) |
| `s[i]` | `s[i]`, an `int` |
| `s[i..]`, `s[..j]`, `s[i..j]` | `s.sublist(i)`, `s.sublist(0, j)`, `s.sublist(i, j)` |
| `c in s`, `c !in s` | `s.contains(c)`, `!s.contains(c)` |
| `s <= t` | `s.isPrefixOf(t)` |
| `s < t` | `s.isProperPrefixOf(t)` |
| `[c]`, `['a', c]` | `ValueString.fromCodePoints([c])`, `ValueString.fromCodePoints([0x61 /* a */, c])` |
| `c == d`, `c != d`, `c < d`, `c <= d`, `c > d`, `c >= d` on characters | the same operators on `int` |

Dafny has no `>` and `>=` on strings. Why the two prefix tests are methods: `<` on strings reads as
alphabetical order to a Dart reader.

**Characters.** A `char` is an `int` that holds the Unicode scalar value, because Dart has no type for a
character and the elements of a `ValueString` are such integers. A literal is written in hexadecimal
without padding, and one from U+0021 to U+007E has the character beside it in a comment, whatever way
the Dafny spells it: `'{'` is `0x7B /* { */`, `' '` is `0x20`, `'\n'` is `0xA` and `'\U{1F600}'` is
`0x1F600`. Why the comment: a person has to accept the Dart in review, and nobody can review a parser
that is full of bare numbers.

```dafny
function Bracketed(text: string): string { ['['] + text + [']'] }

function Skip(text: string): string {
  if |text| == 0 then text else
    match text[0]
    case ' ' | '\n' => text[1..]
    case '{' => "open"
    case _ => text
}
```

```dart
ValueString bracketed(ValueString text) =>
    ValueString.fromCodePoints([0x5B /* [ */]) +
    text +
    ValueString.fromCodePoints([0x5D /* ] */]);

ValueString skip(ValueString text) {
  if (text.isEmpty) {
    return text;
  }
  return switch (text[0]) {
    0x20 || 0xA => text.sublist(1),
    0x7B /* { */ => ValueString('open'),
    _ => text,
  };
}
```

A display checks its numbers when it runs, like every other way to make a `ValueString` from outside
the package. The check never fails in generated code, because Dafny proved that each is a character.

A `set<char>` is a `ValueSet<int>`, and a map with `char` keys a `ValueMap` with `int` keys. Quantifiers
and set comprehensions range over them as over any other. A `seq<char>` is always the string type and
never a `ValueSeq<int>`, also when the element type is a synonym of `char` that another module only
provides. That is why `char` is refused as some type arguments; see [Types](#types). The conversions
are under [Conversions](#conversions), and a public function takes no `char`; see
[Public and private](#public-and-private).

What stays refused with the option:

- `+` and `-` on characters, which are deferred. Convert to `int` and back: `(c as int + 1) as char`;
- a string as the range of a quantifier or a set comprehension, which is deferred. Write a recursive
  function over the index;
- `s[..]`, which is `s`, as for a sequence;
- a character as a default value, because the list of [default values](#parameters) is closed;
- the string literals as patterns and the string defaults named above.

What it costs: a caller converts text at the boundary. `ValueString(text)` makes one from a Dart
`String` and throws a `FormatException` on a lone surrogate, because Dafny's proofs take every
character for a Unicode scalar value. `toString()` gives the `String` back. Each conversion is linear
in the length of the text. So use the option for a library that has to look at characters, and leave
it out for one that only compares and joins strings.

Cases: `strings`, `strings_empty`, `refuse_string_length`, `refuse_string_operations`, `refuse_char`,
`strings_code_points`, `strings_inspect`, `refuse_code_points_whole_slice`,
`refuse_code_points_char_pattern`,
`value_string_name`, `refuse_code_points_literal_pattern`, `refuse_code_points_default`,
`refuse_code_points_empty_default`, `refuse_code_points_field_default`,
`refuse_code_points_default_constant`, `refuse_code_points_string_quantifier`,
`refuse_code_points_char_parameter`, `refuse_code_points_char_arithmetic`,
`refuse_code_points_char_default`, `refuse_code_points_char_type_argument`,
`refuse_code_points_char_duplicate_key`,
`defaults_code_points`, `runtime_export_code_points`.

## Sequences, sets and maps

Dart's `List`, `Set` and `Map` compare by identity, and Dafny's collections compare by content.
The translator uses three immutable value types from the runtime package, each with `==` and
`hashCode` that follow the contents.

Why value types and not plain Dart collections with equality at the use sites: equality does not
stay at the use sites. A set of sets, a map keyed by a sequence, or a datatype with a sequence
field all need the *inner* collection to answer `==` and `hashCode` by content, and a Dart `List`
cannot. Value types also make the generated classes simple: every field is compared with `==`.
The cost is at the boundary, where hand-written Dart converts with `ValueSeq(list)` and
`seq.toList()`.

### seq

| Dafny | Dart |
|---|---|
| `[]` | `ValueSeq<T>.empty()`, or `.empty()`; see [Dot shorthands](#dot-shorthands) |
| `[a, b]` | `ValueSeq<T>([a, b])` |
| `\|s\|` | `s.length`; see [Lengths](#lengths-and-other-integers-that-stay-native) |
| `s[i]` | `s[i]` |
| `s[i..]` | `s.sublist(i)` |
| `s[..j]` | `s.sublist(0, j)` |
| `s[i..j]` | `s.sublist(i, j)` |
| `s + t` | `s + t` |
| `x in s`, `x !in s` | `s.contains(x)`, `!s.contains(x)` |
| `s == t` | `s == t` |

`s[..]` is refused: it is `s`.

A slice is a view on the same storage, so a function that peels `s[1..]` step by step does
constant work per step and not a copy.

### set

| Dafny | Dart |
|---|---|
| `{}` | `ValueSet<T>.empty()`, or `.empty()` |
| `{a, b}` | `ValueSet<T>([a, b])` |
| `x in s`, `x !in s` | `s.contains(x)`, `!s.contains(x)` |
| `s + t` | `s.union(t)` |
| `s * t` | `s.intersection(t)` |
| `s - t` | `s.difference(t)` |
| `s <= t` | `s.isSubsetOf(t)` |
| `\|s\|` | `s.length` |
| `s == t` | `s == t` |

Why methods and not operators: `a * b` for an intersection reads as arithmetic to a Dart reader,
and `union`, `intersection` and `difference` are the names Dart's own `Set` uses.

### map

| Dafny | Dart |
|---|---|
| `map[]` | `ValueMap<K, V>.empty()`, or `.empty()` |
| `map[k := v, l := w]` | `ValueMap<K, V>({k: v, l: w})` |
| `m[k]` | `m[k]` |
| `k in m`, `k !in m` | `m.containsKey(k)`, `!m.containsKey(k)` |
| `m[k := v]` | `m.withEntry(k, v)` |
| `m.Keys` | `m.keys`, a `ValueSet<K>` |
| `\|m\|` | `m.length` |
| `m == n` | `m == n` |

A display that has one constant key twice is refused, because Dart reports it: a string, a `bool`, a
constructor without fields, or a tuple of those. With `--code-points` a string is no Dart constant, so
a display with one string twice is translated, and the last entry counts, as in Dafny. A character
literal is a constant there, and two spellings of one character are one key.

`m[k]` returns `V` and never null, unlike Dart's `Map`. Dafny proved the key is present.

### Order

Dafny's sets and maps have no order, and nothing in the compiled subset can observe one. Dart code
can, by iterating or printing. The runtime collections iterate in **insertion order**: the order
of the literal, of the source of a comprehension, or of the left operand and then the right. It
never depends on hash codes, so one program gives one order on every run and every platform. Two
equal sets built in different orders may iterate differently; they are still equal and hash alike.

Cases: `sequences`, `sets`, `maps`, `lengths`, `strings_inspect`, `refuse_duplicate_key`,
`refuse_code_points_char_duplicate_key`.

## Quantifiers and set comprehensions

A quantifier is compiled when its one bound variable is drawn from a collection.

| Dafny | Dart |
|---|---|
| `forall x <- c :: P` | `c.every((x) => P)` |
| `exists x <- c :: P` | `c.any((x) => P)` |
| `set x <- c :: f` | `ValueSet<T>([for (final x in c) f])` |
| `set x <- c \| P :: f` | `ValueSet<T>([for (final x in c) if (P) f])` |
| `set x <- c \| P` | `ValueSet<T>([for (final x in c) if (P) x])` |

`c` is a sequence or a set. It may also be a map, which Dafny reads as its keys: `c.keys` in Dart.
`c` is never a string, with `--code-points` either: write a recursive function over the index. It is
deferred, and without the option it could not be right, because Dart would go through code units.
`T` is the element type of the result. A variable that neither `P` nor `f` uses is written `_` in a
set comprehension.

```dafny
predicate IsObsoleted(edges: seq<Edge>, slug: string) {
  exists edge <- edges :: edge.live && edge.target == slug
}
function LiveTargets(edges: seq<Edge>): set<string> {
  set edge <- edges | edge.live :: edge.target
}
```

```dart
bool isObsoleted(ValueSeq<Edge> edges, String slug) =>
    edges.any((edge) => edge.live && edge.target == slug);

ValueSet<String> liveTargets(ValueSeq<Edge> edges) => ValueSet<String>([
  for (final edge in edges)
    if (edge.live) edge.target,
]);
```

Dafny turns `x <- c` into the range `x in c`, so `forall x | x in c :: P` is the same quantifier
and is accepted too. Quantifiers nest.

Refused: a quantifier without a collection, such as `forall i :: 0 <= i < |s| ==> P`; more than one
bound variable; a `forall` or `exists` with a further range after `|`; a bound variable whose
declared type is narrower than the element type; a string as the collection; map comprehensions;
`seq(n, f)`.

Why this form only: it is the one form whose Dart is obviously the same computation. The body of a
quantifier is expression position, so it cannot hold a `let`.

`every` and `any` call the closure at once and do not keep it. That matters inside a loop; see
[Quantifiers in a loop](#quantifiers-in-a-loop).

Cases: `quantifiers`, `quantifier_ranges`, `quantifier_type_names`, `match_known_constructor`, `tuples`, `modules`,
`loops_closures`, `strings_inspect`, `refuse_unbounded_quantifier`,
`refuse_code_points_string_quantifier`.

## Tuples

A tuple of two or more components is a Dart record. Records already have structural `==`,
`hashCode` and `toString`.

| Dafny | Dart |
|---|---|
| `(A, B)` as a type | `(A, B)` |
| `(a, b)` | `(a, b)` |
| `t.0`, `t.1`, `t.2` | `t.$1`, `t.$2`, `t.$3` |
| `var (a, b) := t;` | `final (A a, B b) = t;` |
| `case (p, q) =>` | `(p, q) =>` |

Dafny counts components from 0 and Dart from 1. The empty tuple and a tuple with a ghost component
are refused.

Cases: `tuples`, `match_patterns`.

## Type arguments

The translator never relies on Dart's type inference agreeing with Dafny's. It writes type
arguments on

- every call to a constructor of a generic datatype: `Some<String>(text)`, `Err<Graph>(error)`;
- every call to a generic function: `getOr<String>(found, '')`. A static function of a generic datatype
  takes the type arguments of the datatype ahead of its own, `Result.of<String, BigInt>(text, number)`,
  and the class in front takes none. A call of an instance method names only the method's own;
- every generic function used as a value: `_single<BigInt>`, by the same rules;
- every collection it builds: `ValueSeq<String>([a, b])`, `ValueMap<String, Entry>.empty()`. The
  one exception is an empty collection in a place that states its type, which is `.empty()`; see
  [Dot shorthands](#dot-shorthands);
- every `is` test on a generic datatype: `option is Some<T>`;
- and it writes the type of every `final` and of every accumulator.

Patterns carry none, because Dart fills them in from the type being matched.

Types that the author wrote, in parameters, results, fields and synonyms, keep type synonyms as
written. Types that the translator derives, which are all the ones in the list above, have
synonyms fully expanded, so the output does not depend on how Dafny's inference happened to name
a type.

Why: `None()` on its own is `None<dynamic>` to Dart, and `flag ? None() : Some(1)` without help is
an `Object`. Explicit arguments cost a few characters and remove the question.

Cases: `datatype_generic`, `datatype_methods`, `let_if`, `modules`.

## Dot shorthands

Dart lets a value be written without the name of its type where the place it stands in already
fixes that type: `.red` for `Light.red`, `.empty()` for `ValueSeq<String>.empty()`. The translator
writes two things this way and nothing else:

- a value of an enum, `.red`;
- an empty sequence, set or map, `.empty()`. With `--code-points` the empty string counts as an empty
  sequence, which it is in Dafny; without the option it is `''`.

It writes the short form only in the places of this table, and only when the type of the place,
with type synonyms expanded, is the enum or the collection type of the value.

| Place | Its type | Example |
|---|---|---|
| the value a function returns, after `=>` or `return` | the result type | `Light start() => .red;` |
| the value of a `final`, or of an accumulator | the type written in front of the name | `final Light first = .red;` |
| an argument of a function or constructor of the library | the type of the parameter | `Lamp(name, .red, .empty())` |
| the default value of a parameter; an empty collection has `const` in front there | the type of the parameter | `[Kind kind = .updates]`, `[ValueSeq<String> rest = const .empty()]` |
| the right side of `==` or `!=` | the type of the left side | `light == .red` |
| a pattern of a `switch`: a whole case, one side of `\|\|`, a component of a tuple pattern | the type of the value it is matched against | `.red \|\| .amber => true`, `(.red, .red) => true` |
| the pattern of a field in an object pattern | the declared type of the field | `Lamp(light: .red)` |

A place hands its type on to both branches of a conditional that stands in it, and to every case
body of a `switch` expression that stands in it: `first ? .red : .green`. The right side of `==`
and `!=` is the exception: Dart does not carry the type of the left side into a conditional or a
`switch` there, so their values are written in full: `light == (stop ? Light.red : Light.green)`.

Everywhere else the value is written in full. In particular:

- a parameter or a field whose declared type is a type parameter, even where the call or the
  matched value fixes it: `getOr<Light>(option, Light.red)`, `Some<Light>(Light.red)` and the
  pattern `Some(value: Light.red)`;
- the left side of `==` and `!=`, and an operand of any other operator: `Light.red == light`,
  `tags + ValueSeq<String>.empty()`;
- an element of a collection, a key or value of a map, and a component of a tuple:
  `ValueSeq<Light>([Light.red, Light.green])`, `(Light.red, ValueSeq<String>.empty())`;
- an argument of a method of the runtime package: `lights.contains(Light.red)`;
- the value that a lambda returns and an argument of a call of a function value: `(BigInt x) => Light.red`,
  `f(Light.red)`;
- the new values of a tail call: `(light, steps) = (Light.red, Steps._(steps - 1));`.

Nothing else is ever shortened. A constructor of a datatype is called by its class name, a
constant of `BigInt` is `BigInt.zero`, and a literal of a bounded newtype is `N._(7)`.

Why these two: they are the cases where the type name adds nothing a reader does not have on the
same line. Why only these places: in each of them Dart takes the type from a declaration the
translator wrote or from the value next to it, so the short form cannot come to mean something
else.

Cases: `shorthands`, `shorthands_nested`, `strings_code_points`, `datatype_enum`, `match_patterns`, `docs`, `default_parameters`.

## Erasure

Dafny decides what is ghost, and the translator drops exactly that.

| Dafny | In the Dart |
|---|---|
| `lemma`, `ghost function`, `ghost predicate` and other ghost declarations, in a module or inside a datatype | nothing |
| `least predicate`, `greatest predicate`, `twostate predicate` | nothing; Dafny makes them ghost |
| the mark `older` on a parameter | nothing; the parameter stays |
| `requires`, `ensures`, `decreases`, `witness`, also the `requires` of a lambda | nothing |
| a `ghost` parameter | absent from the function and from every call |
| a `ghost` field | absent from the class: from its header, `==`, `hashCode` and `toString` |
| `ghost var x := e; body` | `body` |
| `assert P; e`, `calc { ... } e`, `reveal F(); e`, a lemma call `L(x); e` | `e` |
| type characteristics and variance marks | nothing |

An expression that Dafny evaluates only for proof keeps its position: the `e` after an erased
statement is in statement position when the whole was.

A `requires` clause is erased on a private function and refused on a public one; see
[Public and private](#public-and-private).

An `opaque` function is an ordinary function in Dart. `hide`, `reveal` and a `forall` statement in
front of an expression are proof steps and go.

Cases: `erasure`, `erasure_statements`, `ghost_members`, `opaque_functions`, `probe`, `docs`.

## What must be proved

The Dart is worth as much as the proof behind it, so the translator refuses a program whose proof
has a known hole, wherever it is, in ghost code too.

- **Every file is verified in this run.** Dafny verifies the file on the command line and compiles
  the files it includes without verifying them, and says nothing about it. `tool/translate.sh`
  passes `--verify-included-files`. The translator refuses a program with a declaration from a file
  that Dafny was not asked to verify, which includes compiled libraries.
- **No `assume`,** with or without `{:axiom}`, at any depth: inside `assert ... by`, `calc` and
  lemmas as well as in front of an expression.
- **No allowed warnings.** Dafny takes a loop or a `forall` statement without a body on trust and only
  warns. A warning stops the translation, and the translator refuses a run with `--allow-warnings`,
  which would let it pass.
- **No ghost declaration without a body.** Its specification would be assumed.
- **Attributes that steer the verifier.** They say how it splits its work, how long it may take
  and what it instantiates, and they leave no trace in the Dart: `autoRevealDependencies`,
  `contradiction`, `disableNonlinearArithmetic`, `error`, `focus`, `fuel`, `induction`,
  `inductionTrigger`, `isolate_assertions`, `opaque`, `priority`, `resource_limit`, `rlimit`,
  `split_here`, `subsumption`, `tailrecursion`, `timeLimit`, `timeLimitMultiplier`, `transparent`,
  `trigger`, `vcs_max_cost`, `vcs_max_keep_going_splits` and `vcs_max_splits`.
- **`{:dart_nullable}`, on a datatype only.** It is the one accepted attribute that changes the Dart, and
  so it is not on that list: it adds the two members of
  [An option and a nullable value](#an-option-and-a-nullable-value). It opens no hole, because it adds no
  assumption, skips no obligation and changes no code that is translated from Dafny.

Every other attribute is refused, on any declaration, parameter, statement or expression. Some turn
proof obligations into assumptions: `{:verify false}`, `{:only}`, `{:axiom}` and
`{:selective_checking}`, the last without any warning from Dafny. Some change what compiled code
means: `{:extern}`, `{:compile}` and `{:nativeType}`. An attribute written `@Name` is refused too;
write `{:name}`.

Two things are outside these checks. `--no-verify` skips the proof altogether; it is for tests of
the translator, and the header of the Dart then says that it is not verified. `tool/translate.sh`
takes a `.dfy` file and no project file, which could bring that option along. And a proof is only as good as its specification, which a person has to read.

Cases: `opaque_functions`, `docs_members`, `includes`, `refuse_extern`, `refuse_selective_checking`,
`refuse_unknown_attribute`, `datatype_nullable`, `refuse_dart_nullable_place`, `refuse_axiom`, `refuse_assume`, `refuse_ghost_without_body`, and the
checks on includes, warnings and `--no-verify` in `tool/test.sh`.

## Doc comments

A Dafny doc comment becomes a `///` comment on the Dart declaration that the Dafny declaration
turned into. The text is what Dafny reports as the declaration's docstring, one `///` line per
line, with `///` alone for an empty line. An ordinary comment is not carried over.

| Dafny | Dart |
|---|---|
| the module that is the file's only top-level declaration | the library doc comment, followed by `library;` |
| a datatype | the enum, the final class or the sealed class |
| a constructor | its subclass or its enum value |
| a field | the parameter of the class header that declares the field |
| a newtype, a type synonym | the extension type, the typedef |
| a function, a predicate | the function or the method |

The doc comment of a one-constructor datatype is the datatype's; its constructor's is dropped. A
shared field's abstract getter carries the doc comment of that field in the first constructor.

```dafny
/** One title and how far its reader got. */
datatype Item = Item(
  /** The title on the cover. */
  title: Title,
  /** How far the reader got. */
  progress: Progress
)
```

```dart
/// One title and how far its reader got.
final class const Item(
  /// The title on the cover.
  final Title title,

  /// How far the reader got.
  final Progress progress,
) {
  // ...
}
```

Dart takes the comment in front of such a parameter as the doc comment of the field, and `dart
doc` shows it there. The constructor itself has no doc comment. The output is clean under the
house lints of the cases package; it does not promise `public_member_api_docs`, which reports a
primary constructor without a comment of its own and every declaration that the Dafny left without
one.

**References.** A bracketed Dafny name `[Name]` is rewritten to the Dart name when it names
exactly one translated top-level declaration, enum value or method of the library: `[BuildGraph]` becomes
`[buildGraph]`, `[Keep]` becomes `[Verdict.keep]` and `[GetOr]` becomes `[Result.getOr]`. Anything else in brackets stays as written,
which is right for parameters and fields.

```dafny
/** What to do with [item]: [Keep] it until it is [Finished]. */
function Judge(item: Item): Verdict { if IsDone(item) then Discard else Keep }
```

```dart
/// What to do with [item]: [Verdict.keep] it until it is [Finished].
Verdict judge(Item item) => isDone(item) ? .discard : .keep;
```

**Angle brackets.** Dart reads a doc comment as Markdown, which takes the `<string, int>` of
`map<string, int>` for an HTML tag and does not show it. So a `<` in front of a letter, `/`, `!` or
`?` becomes `\<`, which shows as `<`. This goes for real HTML too: `<b>` shows as typed. What is
code, a reference or an address stays as written: a code span in backticks that ends on its own
line, a fenced or an indented block, `[seq<int>]`, `<https://dafny.org>`.

```dafny
/** Groups a map<string, int> by key, as `map<int, string>`. */
```

```dart
/// Groups a map\<string, int> by key, as `map<int, string>`.
```

**Hidden characters.** A control or format character other than a tab (the Unicode categories Cc and
Cf, the marks that change the direction of text among them) and the line ends U+2028 and U+2029 are
written as in a [string literal](#strings): `\u{202E}`. The joiner inside some emoji is one of them.
Any other character, `é` included, stays as written.

The translator writes no other comments, apart from the header and four fixed texts: the doc
comment on the constructor of an extension type, the paragraph
`Recursive: a large input can overflow the stack.` at the end of the doc comment of a function
that calls itself (see [What stays recursive](#what-stays-recursive)), and the doc comments on
`fromNullable` and `orNull` of a [marked datatype](#an-option-and-a-nullable-value), with the names of its
constructors filled in.

Cases: `docs`, `docs_members`, `docs_markup`, `datatype_methods`, `datatype_nullable`, `probe`, `erasure`, `named_parameters`, `recursion_kept`.

## Layout and parentheses

`dart format` fixes indentation, line breaks and trailing commas. It keeps blank lines, braces,
parentheses and the choice between `=>` and a block exactly as it finds them, so the translator
must write those as the cases have them.

- **Blank lines.** One blank line after the header, after `library;`, after the import, after the
  export, between top-level declarations and between the members of a class. None inside a function
  body, none between the cases of a `switch`, none between enum values without doc comments. An
  enum value with a doc comment has a blank line before it unless it is the first. The translator
  writes none between the parameters of a class header; `dart format` puts one in front of a
  parameter with a doc comment unless it is the first.
- **Class bodies.** A class has braces around its members. A sealed parent without members ends
  in `;` after its header.
- **Enums.** An enum with a doc comment on any value, or with methods, has one value per line. With methods
  a `;` follows the last value. `dart format` lays
  out the others.
- **Braces.** Every `if` statement, every `while (true)` and every for-in loop has braces.
- **Bodies.** `=>` or a block as [if, let and the shape of a body](#if-let-and-the-shape-of-a-body)
  says.
- **Strings.** Single quotes.

**Parentheses** come from the Dafny tree and Dart's precedence, never from the parentheses the
author typed. From tightest to loosest, the Dart the translator writes has: a name, literal, call,
index, member access or constructor call; prefix `-` and `!`; `*` and `%`; `+` and `-`; the
comparisons `<`, `<=`, `>`, `>=`, `is` and `is!`; `==` and `!=`; `&&`; `||`; the conditional
`?:`; and the function literal `(A x) => e`. A dot shorthand is in the tightest group.

- An operand that binds looser than its operator is parenthesized: `(a || b) && c`.
- A right operand that binds exactly as tight as its operator is parenthesized, so the Dart keeps
  the shape of the Dafny tree: `a - (b - c)`, `!a || (!b || c)`.
- An operand of `==` or `!=` that is itself a comparison or an equality is parenthesized:
  `(x == y) == (y == z)`.
- The receiver of a method call, and the operand of a prefix operator, is parenthesized unless it
  is in the tightest group: `(i + BigInt.one).toInt()`, `!(a || b)`.
- A conditional is parenthesized as an operand, as a condition and as a `then` branch. It is not
  parenthesized as an `else` branch, an argument or an element, nor as the right side of an
  assignment: `acc += take ? item : BigInt.zero;`.
- A function literal is parenthesized when it is called, `((BigInt m) => m + BigInt.one)(n)`, and in
  either branch of a conditional, the `else` branch included: `up ? _increment : ((BigInt x) => x - BigInt.one)`.
  A reader could otherwise take what follows the arrow for a part of the conditional. It is not
  parenthesized as an argument or as the value of a `return`.
- Between commas, an item with a `<` outside all brackets is parenthesized when a later item has a
  `>` in front of a parenthesis: `both((a < b), c > (a + b) * c)`. Dart would read `a < b, c > (` as
  the start of a generic call. This holds for arguments, elements, record components and map
  entries.

Cases for the last rule: `comparison_lists`.

## Refusals

The translator reports a refusal through Dafny's error reporter. Dafny prints it as an error with
a position, `dafny build` fails, and no Dart file is written.

```
input.dfy(<line>,<column>): Error: Dart backend: unsupported requires clause on public function 'Head': a function that Dart can call must be total, because Dart callers are not verified; remove the precondition or leave the function out of the module's default export set
```

**The message shape** is fixed:

```
Dart backend: unsupported <construct>: <reason>
```

- `<construct>` is one of the phrases in the tables below. It names the Dafny construct, and the
  declaration in single quotes when there is one.
- `<reason>` is one sentence without a final full stop. It says why, and what to write instead
  when there is something to write.
- The position is the name of a refused declaration, the clause, parameter or field for a refusal
  about a signature, the attribute or the `assume` itself, and Dafny's own position for a refused
  expression, default value or pattern. A refused type is reported where it is written, or at the
  expression that has it when nobody wrote it there. A name collision is reported at the later of the two
  declarations, shadowing at the inner variable, and a variable with the name of the accumulator
  at that variable.

**Refusals do not cascade.** A refused declaration is reported once, and its signature, members
and body are not examined. A refused expression is reported once, and its subexpressions are not
examined. A use of a refused declaration is not reported again. A function with a refused function type in
its signature gets no second one for its body, which has the type only because the signature asks for it. The translator does report every
independent refusal in the program, not only the first.

**Everything unlisted is refused.** The tables below name the constructs an author is likely to
meet. For any other declaration or expression the phrase is `declaration of kind <K>` or
`expression of kind <K>`, with Dafny's own name for the node.

### Declarations

| Phrase | Refused because |
|---|---|
| `class 'N'`, `trait 'N'` | classes, traits and the heap are outside the compiled subset |
| `method 'N'`, `constructor 'N'`, `iterator 'N'` | methods and statements are outside the compiled subset; write a function |
| `codatatype 'N'` | only finite datatypes are compiled |
| `type 'N'` (abstract) | a type without a definition has no Dart |
| `subset type 'N'` | its constraint would be invisible to Dart; use a bounded newtype or the base type |
| `type synonym 'N'` | it has type parameters; deferred |
| `newtype 'N': its base type is not int` | only integer newtypes are compiled; a newtype over `real` is refused here |
| `newtype 'N': its constraint is not a range` | the constraint must bound the variable between two integer literals |
| `newtype 'N': its range is not within` -9007199254740991 and 9007199254740991 | a Dart int is exact only there on the web |
| `newtype 'N': it has members` | deferred |
| `constant 'N'` | deferred; write a function without parameters |
| `function 'N'` | it has no body, is a function by method, or has a `reads` clause |
| `parameter 'p' of function 'N'` | it has no default value and follows a positional parameter that has one, or it is positional with a default value and the function has a `nameonly` parameter; Dart allows neither |
| `default value of parameter 'p' of function 'N'` | it is not a Dart constant from the list, which a character is not, and with `--code-points` a string is not either; see [Parameters](#parameters) |
| `lemma 'N'` | it has no body |
| `module 'N'` | it is abstract, refines another module, or is nested in another module |
| `attribute {:a} on 'N'`, `attribute @A on 'N'` | it is neither one of the attributes that only steer the verifier nor `{:dart_nullable}` on a datatype of the right shape, without an argument, that the default export set does not only provide; `N` is the innermost declaration around it |
| `assume statement on 'N'` | it leaves something unproved |
| `name 'X'` | two declarations or two variables would share the Dart name `X`, a variable has the name that the accumulator of its function's loop needs, a variable has the name of a type parameter, a method would have the name of something else in its class or in the library, a member of a class with methods would hide a declaration from them, a declaration would meet `fromNullable` or `orNull` of a datatype marked `{:dart_nullable}` (see [Names](#names)), a type is named `get` or `main`, or the name contains `?` or starts with a digit |
| `field of constructor 'C'` | the field has no name, the constructor has more than 19 fields, or the field breaks a rule for parameters: no default value after a positional field that has one, a positional default value next to a `nameonly` field, or a default value that is not a Dart constant, which with `--code-points` a string is not either |
| `ghost constructor 'C'` | erasing it would change the datatype's shape |
| `requires clause on public function 'N'` | a function that Dart can call must be total |
| `parameter 'p' of public function 'N'` | its type contains the subset type `nat`, or `char` with `--code-points`; a Dart caller could pass a negative number or an int that is no Unicode scalar value |
| `receiver of public function 'N' of datatype 'D'` | the datatype contains `nat`, or `char` with `--code-points`, and a Dart caller could call the method on a value with a negative number or an int that is no Unicode scalar value; use `int`, a bounded newtype or `string` in the field, or leave the function out of the default export set |
| `variable 'x'` | it has the name of another variable in scope |
| `build` | more than one source file was given, a file of the program was not verified, `--allow-warnings` is on, or `--unicode-char` is off |

### Types

| Phrase | Refused because |
|---|---|
| `type 'char'` | without `--code-points` only whole strings are compiled; Dafny and Dart disagree on what a character is |
| `type argument 'char' of 'N'` | with `--code-points`: `N` holds a sequence of its type parameter, and a string is a `ValueString` and not a `ValueSeq`; write `N` for string |
| `type 'bv8'` and other bitvectors, `type 'ORDINAL'` | outside the compiled subset |
| `type 'multiset'`, `type 'iset'`, `type 'imap'`, `type 'array'` | outside the compiled subset |
| `type '()'` | deferred |
| `function type` | a public function takes no function, because a closure written in Dart is not verified, and returns none, because no proof covers a call from Dart; a field, a tuple and a collection hold none, because they are compared by content; a type argument is none, because generic code may keep its value in one of those; an arrow `~>` can read the heap; anywhere else but in the places listed under [Function values](#function-values) |

A reference type is reported as the `class` or `trait` it names.

### Expressions and patterns

| Phrase | Refused because |
|---|---|
| `string length`, `string index`, `string slice`, `string membership`, `string comparison` | Dafny counts Unicode scalar values and Dart counts UTF-16 code units; with `--code-points` they are compiled |
| `character arithmetic` | with `--code-points`: `+` and `-` on characters are deferred; convert to int and back |
| `function value` | a lambda with a `reads` clause, which can read the heap |
| `function value 'N'` | the function has a named parameter, which the positional type of a function value cannot name; write a lambda that calls it |
| `quantifier` | only `forall x <- c :: P` and `exists x <- c :: P` over a seq, set or map are compiled; with `--code-points` a string as the range is refused here, and a recursive function over the index does it |
| `set comprehension` | only `set x <- c \| P :: f` over a seq, set or map is compiled; a string as for a quantifier |
| `map comprehension`, `sequence construction` | deferred; write a recursive function |
| `let-such-that` | its value is whatever satisfies a predicate, and there is no Dart for that |
| `let expression` | a let is compiled only at the start of a function body, a branch or a match case |
| `let pattern` | only a variable or a tuple of variables can be bound by a let |
| `field access 'f'` | the field is not in every constructor of its datatype; use match |
| `datatype update` | deferred; construct the value |
| `sequence slice` | a slice without bounds, `s[..]`, is the whole sequence; use the sequence |
| `sequence update`, `sequence comparison` | deferred |
| `set comparison` | only `<=` and `==` are compiled |
| `map operation` | only lookup, `in`, update, `Keys` and `\|m\|` are compiled |
| `match: no case for constructor 'C'` | Dart needs every case written out |
| `match on a known constructor` | Dart knows the constructor already, so the other cases would be dead code; use one match, or match on a new variable |
| `match in statement position` | Dart does not see that the cases cover the type; let the last case cover the rest, or move the case bodies into functions |
| `discriminator 'C?'` | Dart knows already that it is true |
| `constant condition` | it cuts off a part of the Dart |
| `equality` | Dart knows that the two sides have different constructors |
| `map display` | it has a constant key twice; a character counts as one, however it is spelled |
| `constructor pattern` | it leaves out the arguments of a constructor with fields |
| `literal pattern` | a literal of type int or real cannot be a Dart constant pattern; compare with if, or for an integer match on a bounded newtype; with `--code-points` a string literal cannot be one either |
| `ghost field pattern` | a case cannot test a field that does not exist when the program runs; write `_` or a variable |
| `conversion` | only conversions between int, real and bounded newtypes are compiled, and with `--code-points` those to and from char |
| `type test` | `is` is outside the compiled subset |
| `tuple` | it has no components or a ghost component |

## Golden cases

Each directory under `translator/test/cases/` is one case. It holds `input.dfy` and exactly one
of:

- `expected.dart`, the exact bytes the translator must produce for `input.dfy` after
  `dart format`; or
- `expected.refusal`, for an input the translator must refuse. Its directory name starts with
  `refuse_`. Each line is a substring that the output of `dafny build` must contain: the file and line
  of each error, as in `input.dfy(4,`, and a line with the start of each message.

A case may also hold `translate.options`, one line whose words `tool/test.sh` passes to
`tool/translate.sh` after the stem, as in `--code-points`. The header of its `expected.dart` has the
line `// Strings: code points` exactly when that option is in the file. The case
`strings_code_points` alone has an `analysis_options.yaml`: it pins the class name `ValueString_`,
which the lint `camel_case_types` reports, and generated code takes no ignore for it, so the lint is
off in that directory only.

**A case with `expected.dart` passes** when `input.dfy` verifies, the translation succeeds, and
the formatted output equals `expected.dart` byte for byte. Format with language version 3.14 and a
page width of 80, as `tool/translate.sh` does, because `dart format` follows the language version.

**A case with `expected.refusal` passes** when `dafny build` fails, no Dart file is written, every
line of the file occurs in the output, and every `Dart backend:` error in the output contains one
of the file's `Dart backend:` lines. The last condition is what "refused for the stated reason
only" means. Every refusal input verifies, so the refusal is the only thing wrong with it.

`translator/test/` is also a Dart package, `dafny_dart_cases`. `dart analyze` there checks that
every `expected.dart` is clean under the house lints, and `dart test` runs behaviour tests under
`translator/test/test/` that import the `expected.dart` files. The tests check what the bytes
cannot show: structural equality and hashing, nested collections, Euclidean division on negative
operands, short-circuit order, string escapes. `tool/test.sh` runs them on the VM and, compiled with
dart2js, under node, which must be on `PATH`. They pass in a browser with dart2js and dart2wasm too.

An input may include a file from `translator/test/shared/`. `tool/test.sh` also checks what a golden
case cannot show: that a mistake in an included file stops the translation, that the translator
refuses a build that did not verify an included file, that a warning stops the translation and
cannot be allowed, that a project file is no input, that unverified Dart says so, that an argument
the plugin does not know stops the run, and that `--code-points` gives the same bytes before and after
an option of Dafny, with the line on strings before the one on the missing proof.

| Case | Covers |
|---|---|
| `probe` | a first end-to-end file: module doc, newtype, sealed class, match, ghost code erased |
| `datatype_enum` | all-nullary datatype as enum; match, equality and discriminator on it, in short form; values that are Dart keywords |
| `datatype_record` | one constructor as a final class named after the type; fields, construction, nested pattern, equality |
| `datatype_sealed` | several constructors as a sealed class, with and without a body; nullary subclasses; a field every constructor has; discriminators and their negation |
| `datatype_generic` | generic datatypes and functions; explicit type arguments; `const` on closed nullary constructors; nested patterns |
| `datatype_methods` | functions declared in a datatype as methods of an enum, a final class and a sealed class; `match this`; `this.` in front of a member with the name of a parameter, a let variable, a pattern variable, a closure's variable or the accumulator; static functions, also of a generic datatype; loops on `this`, a for-in loop next to a field and a type parameter named `item` among them, and recursion on another value or at other type arguments; private methods, also with a precondition, a `nat` parameter or a `nat` in the datatype; public methods on datatypes that are only provided; the export of a type that a public method uses, and none of one that a private method uses; a field with the name of a function, in a datatype without functions |
| `datatype_nullable` | `{:dart_nullable}` on a generic option with a method, and on a datatype without type parameters whose field is named and whose other constructor has a ghost field; an option of an option; `orNull` and `fromNullable` as names on a datatype without the attribute, and as private functions |
| `datatype_recursive` | recursive datatypes and functions; nested patterns; a pattern variable that would hide a function; a loop with an accumulator in a `switch` statement; recursion that stays, with its note; the export of `ValueSeq` |
| `match_patterns` | literal, wildcard, binder, alternative, tuple and nested patterns; unused binders left out |
| `booleans` | `&&`, `\|\|`, `!`, `==>`, `<==`, `<==>`; short-circuit order; negation of a length test |
| `integers_bounded` | newtype ranges, the checking constructor with and without a zero in range, digit separators, literals, arithmetic, Euclidean `/` and `%`, comparison, conversions; an import without an export |
| `integers_big` | `BigInt` literals of every size, arithmetic, Euclidean `/` and `%`, chained comparison, parentheses |
| `lengths` | `isEmpty` and `isNotEmpty`, native comparisons, indexes and slice bounds, `BigInt.from` where a length is a value |
| `strings` | literals and every escape, equality, concatenation, string patterns; declarations outside a module |
| `strings_code_points` | with `--code-points`: the functions of `strings` over `ValueString`; the empty string in short and in full; loops that collect or carry a string; strings in a datatype, a sequence, a map and a synonym; one key twice in a map display; a datatype `ValueString`, which becomes `ValueString_` |
| `strings_inspect` | with `--code-points`: length, index, slices, `in` and the two prefix comparisons; character literals, comparisons, patterns and conversions, a product that would be a negative zero among them; displays of characters; sets and maps of characters; a loop over a string, in the while form; `char` as a type argument, also next to a ghost sequence and in a method, and pairs of characters where `char` is refused; a synonym of `char` that another module only provides; a tokenizer |
| `value_string_name` | without the option, a datatype and constructor `ValueString`, which keep the name |
| `sequences` | literals, index, the three slices, `+`, `in`, equality, nesting, functions that peel the head |
| `sets` | literals, `in`, union, intersection, difference, subset, size, sets of sets |
| `maps` | literals, lookup, `in`, update, `Keys`, size, datatype and sequence keys |
| `let_if` | arrow and block bodies, early returns, typed finals, several bindings, primes, statement-form `switch`, `if` and `match` in expression position |
| `quantifiers` | `forall` and `exists` over a sequence, a set and a map; nesting; the three set comprehension forms |
| `tuples` | record types, construction, `.0`, destructuring let, tuple patterns, tuples in collections |
| `erasure` | ghost declarations, parameters, fields and lets; assert, calc and lemma calls; a private function with a precondition |
| `docs` | doc comments on the module, types, constructors, fields and functions; reference rewriting; `witness`; a newtype whose range has no zero; no import |
| `modules` | two modules in one library; a default export set; private names; type synonyms; a private loop; an accumulator typed with a synonym |
| `naming` | lowerCamel with acronyms, Dart keywords, a parameter that would hide a function, primes |
| `naming_main` | a function named `Main` |
| `naming_members` | names of `Object` members, `other` and `get` as fields |
| `docs_members` | doc comments on fields, also on one that overrides a shared getter, and on some enum values; attributes that steer the verifier; a named result |
| `docs_markup` | angle brackets in doc comments, outside and inside code, references and addresses; hidden characters |
| `match_statements` | nested `switch` statements; an `if` inside a case |
| `quantifier_ranges` | quantifiers and set comprehensions with the range written after a bar |
| `quantifier_type_names` | quantifier variables named `num`, `double` and `pragma`, and other variables and fields of those names |
| `newtype_ranges` | every way to write a range; equality between two newtypes |
| `inequality` | `!=` on every kind of type |
| `erasure_statements` | each proof step that may stand in front of an expression |
| `opaque_functions` | `opaque`, `{:opaque}`, `hide`, `reveal`, a `forall` statement, attributes that steer the verifier |
| `ghost_field_patterns` | `_` and a variable as the pattern of a ghost field |
| `arguments` | named arguments out of order, around a ghost parameter and a ghost field |
| `imports` | an opened import and a renamed one |
| `includes` | an included file, in the same library |
| `comparison_lists` | `<` and `>` between commas, where Dart could read a generic call |
| `negative_zero` | negation and products of bounded newtypes that are zero |
| `strings_empty` | `[]` as a string; a character beyond U+FFFF typed in both kinds of literal |
| `match_known_constructor` | a match on a new variable after a test; a `switch` statement whose last case covers the rest; tests that tell Dart nothing; an unused comprehension variable |
| `match_hidden_field` | what stays accepted after a test on a hidden field: a match on a new variable, and one on the owner that leaves the field out; a match, a second test and an equality after a test on a public field, and a match after one on a tuple component |
| `exports_extend` | an export set that extends another; a private function with a precondition next to it |
| `exports_provides` | datatypes that are only provided, in each of the three shapes: private constructors, classes and fields; a hidden `nameonly` field, one with a default value and one named `final`; the export of a type that only a hidden field uses; datatypes that one extended set reveals and another only provides |
| `ghost_members` | ghost members of a datatype; `least`, `greatest` and `twostate` predicates; `older` |
| `loops` | tail calls as loops: one parameter and several, new values that read each other, `let` and `match` in a loop, `continue`, a ghost parameter, a recursive call in a ghost variable, `{:tailrecursion}`, a call that changes nothing |
| `loops_accumulators` | `+`, `-` and `*` on `int` around the call, on either side; a branch that only calls; a start value other than the literal; calls in the branches of an `if` |
| `loops_concat` | `+` on sequences and on strings with the call on the right and on the left |
| `loops_set_accumulators` | a union of sets with the call on the right and a difference as loops, an empty and another base for both, a branch that only calls; a union with the call on the left, and one with the call on either side, which stay recursive |
| `loops_closures` | a quantifier in a condition, in a new value and in an accumulated operand; a set comprehension as a new value |
| `loops_nested` | loops around every nesting of `let`, `if` and `match`; tail calls that leave arguments to their defaults |
| `defaults_code_points` | with `--code-points`: the kinds of constant that stay default values, empty collections of strings among them |
| `loops_accumulator_name` | an accumulator in a library that has a function `acc` |
| `loops_for_in` | walks over a sequence as for-in loops: a tail call, accumulators, a branch that returns from inside, a second parameter that changes, elements that nothing reads, the sequence in ghost code, a `match` on the element, the test in several spellings, the name `item` in ghost code, public and hidden fields of the element; and one function for each condition that keeps the while form |
| `loops_for_in_name` | a walk that keeps the while form in a library that has a function `item` |
| `recursion_kept` | every kind of recursion that stays, a call in a dropped `var` among them, and the note in its doc comment; two functions that call each other, without the note |
| `function_values` | generic functions that take a function, as loops; lambdas with an arrow and with a block, one that captures a variable, one bound by a `let`, one with a block inside a loop with an accumulator, one with two parameters and one with none, one with an inferred type, one called where it stands, and parameters named `num`, `double`, `pragma` and like a function of the library; named functions as values, a generic one, one with a default value, a method and a static method among them, and one bound by a `let`; a function that returns a function and one that takes a function that takes a function; a partial arrow and lambdas with a precondition; what a lambda keeps recursive, also through a quantifier in it, and the `let` that gives the loop back |
| `named_parameters` | `nameonly` on functions, on a one-constructor datatype and on a sealed subclass; named arguments in parameter order; a doc comment on a named field; a named parameter of a loop |
| `default_parameters` | default values as optional positional and optional named parameters; every kind of constant, empty collections among them, on functions, on fields and inside a constructor call; calls that leave arguments to their defaults |
| `runtime_export` | the export of the runtime types that public signatures use, through a field and a synonym; a type that only a private function uses |
| `runtime_export_code_points` | with `--code-points`: `ValueString`, which only a private function uses, is not exported |
| `reals` | `real` as `Rational`: literals, every operator, comparisons, `Floor`, every conversion, a field, a sequence and a synonym; a loop that carries one, and an accumulator over one that stays recursive |
| `shorthands` | every place where `.red` and `.empty()` are written, and every place where they are not |
| `shorthands_nested` | short and full values below the top of a place: in a branch on the right side of `==`, in the argument of a call in a branch, in a tuple pattern, in the new values of a tail call |
| `refuse_class` | a class |
| `refuse_method_loop` | a method with a loop |
| `refuse_real_newtype` | a newtype over `real`, reported once and not again where it is used |
| `refuse_real_default` | a `real` as the default value of a parameter |
| `refuse_real_field_default` | a `real` as the default value of a field |
| `refuse_code_points_default_constant` | with `--code-points`, a default value of type `int`; the reason does not count a string among the constants |
| `refuse_code_points_string_quantifier` | with `--code-points`, quantifiers and a set comprehension over a string |
| `refuse_code_points_char_parameter` | public functions with `char` in the type of a parameter: alone, in a set, in a datatype, in a tuple and under a synonym, also one that another module only provides; a public method called on a datatype with a `char`, and a static one that takes a `char`; a parameter and a method with a string are accepted |
| `refuse_code_points_char_arithmetic` | `+` and `-` on characters |
| `refuse_code_points_char_default` | a character literal as the default value of a field and of a parameter |
| `refuse_code_points_char_type_argument` | `char` for an element parameter: of a function, also under a synonym, of a datatype and of one that holds such a datatype; of functions that have the sequence in the result type, in a datatype and in a set in a tuple; of an instance method and of a static one, whose datatype is accepted |
| `refuse_code_points_char_duplicate_key` | a map display with one character twice, also spelled in two ways and as a converted number |
| `refuse_code_points_char_pattern` | matches on a character without a case for the rest, one of them with one character spelled in two ways |
| `refuse_code_points_whole_slice` | with `--code-points`, a slice of a string without bounds |
| `refuse_real_literal_pattern` | a literal pattern of type `real` |
| `refuse_real_type_name` | a datatype `Rational`, which becomes `Rational_`, next to one with that name |
| `refuse_char` | `char` without the option |
| `refuse_string_length` | `\|s\|` on a string without the option |
| `refuse_string_operations` | a slice, both prefix comparisons, `in`, `!in`, a quantifier and an index on a string without the option |
| `refuse_code_points_literal_pattern` | with `--code-points`, a string literal as a pattern |
| `refuse_code_points_default` | with `--code-points`, a string literal as the default value of a parameter |
| `refuse_code_points_empty_default` | the same for the empty string, written `[]` |
| `refuse_code_points_field_default` | with `--code-points`, a constructor call with a string in it as the default value of a field |
| `refuse_sequence_slice` | a slice without bounds |
| `refuse_lambda` | a function type in a parameter of a public function: alone, in a sequence and under a synonym |
| `refuse_function_result` | a function type in the result of a public function, alone and in a sequence, reported once for each function and not again in its body |
| `refuse_function_field` | a function type as a field of a datatype |
| `refuse_function_tuple` | a function type as a component of a tuple |
| `refuse_function_collection` | a function type in a sequence, as a value of a map and in a nested sequence |
| `refuse_function_type_argument` | a function type as a type argument, written and inferred, of a function and of a datatype |
| `refuse_function_reads` | the arrow `~>` in a parameter, a result, a synonym, a `let` variable and a parameter of a lambda, and a lambda with a `reads` clause that reads nothing |
| `refuse_function_nameonly` | a function with a `nameonly` parameter as a value |
| `refuse_function_match` | a `match` on a function value, and a function in a tuple pattern of a `let` |
| `refuse_lambda_parameter_name` | a parameter of a lambda with the name of a variable in scope, and one whose Dart name another variable has |
| `refuse_sequence_construction` | `seq(n, f)` |
| `refuse_code_points_char_function_value` | with `--code-points`, a generic function that holds a sequence of its type parameter as a value at `char` |
| `refuse_unbounded_quantifier` | a quantifier over an integer range |
| `refuse_newtype_constraint` | a newtype whose constraint is not a range |
| `refuse_newtype_wide` | a newtype whose range reaches 2^53 |
| `refuse_public_requires` | a public function with a precondition |
| `refuse_nat_parameter` | a public function with a `nat` parameter |
| `refuse_public_method_requires` | a public method with a precondition |
| `refuse_public_method_nat_parameter` | a public method with a `nat` parameter |
| `refuse_nat_receiver` | a public instance method on a datatype with a `nat` in a field; the static function next to it is accepted |
| `refuse_datatype_constant` | constants in a datatype, reported once and not again where they are used |
| `refuse_datatype_method` | a method with statements in a datatype that stays usable |
| `refuse_datatype_function_by_method` | a function by method in a datatype, reported once and not again where it is called |
| `refuse_method_name_clash` | every clash between a function declared in a datatype and another name, by position; also a hidden field against a private function, and the names that a class with methods hides from them |
| `refuse_method_name_clash_field` | a method with the name of a field, with the whole message, as in the cases below |
| `refuse_method_name_clash_object_member` | a method `toString` |
| `refuse_method_name_clash_functions` | two functions of one datatype with one Dart name, one of them static |
| `refuse_method_name_clash_enum_value` | a method with the name of an enum value |
| `refuse_method_name_clash_enum_member` | a method `values` on an enum |
| `refuse_method_name_clash_declaration` | a method with the name of a function of the module |
| `refuse_method_name_clash_hidden_function` | a field that would hide a function of the module from the methods |
| `refuse_method_name_clash_hidden_by_member` | a function of the module that a member of the class, `hashCode`, would hide from the methods |
| `refuse_method_name_clash_type_parameter` | a type parameter of a datatype with the name of a method |
| `refuse_method_name_clash_type_parameters` | a type parameter of a method and one of its datatype with one Dart name |
| `refuse_dart_nullable_place` | `{:dart_nullable}` on a function, on a constructor and on a newtype |
| `refuse_dart_nullable_argument` | `{:dart_nullable}` with an argument |
| `refuse_dart_nullable_shape` | `{:dart_nullable}` on datatypes of five other shapes, one with only a ghost field among them |
| `refuse_dart_nullable_provided` | `{:dart_nullable}` on a datatype that is only provided |
| `refuse_dart_nullable_field_or_null` | a field named `orNull` on a marked datatype, with the whole message, as in the cases below |
| `refuse_dart_nullable_field_from_nullable` | the same for `fromNullable` |
| `refuse_dart_nullable_method_or_null` | a function `OrNull` declared in a marked datatype |
| `refuse_dart_nullable_method_from_nullable` | the same for `FromNullable` |
| `refuse_dart_nullable_type_parameter_or_null` | a type parameter `orNull` of a marked datatype |
| `refuse_dart_nullable_type_parameter_from_nullable` | the same for `fromNullable` |
| `refuse_dart_nullable_function_or_null` | a function `OrNull` of the module beside a marked datatype that has no functions |
| `refuse_dart_nullable_function_from_nullable` | the same for `FromNullable` |
| `refuse_dart_nullable_type_or_null` | a datatype `orNull` beside a marked datatype |
| `refuse_dart_nullable_type_from_nullable` | the same for `fromNullable` |
| `refuse_dart_nullable_constructor_or_null` | a constructor class `orNull` beside a marked datatype |
| `refuse_dart_nullable_constructor_from_nullable` | the same for `fromNullable` |
| `refuse_extern` | `{:extern}` |
| `refuse_let_such_that` | `:\|` |
| `refuse_let_in_expression` | a let as an operand |
| `refuse_name_collision` | two constructors that would be one Dart class |
| `refuse_hidden_class_collision` | two datatypes without arguments that are only provided and share a constructor; two enums beside them that may |
| `refuse_hidden_field_name` | a hidden field with the Dart name of a hidden class |
| `refuse_shadowing` | a let variable with the name of a parameter |
| `refuse_partial_field` | a dot on a field that one constructor lacks |
| `refuse_missing_case` | a match that Dafny proved complete without writing every case |
| `refuse_int_literal_pattern` | a literal pattern of type `int` |
| `refuse_ghost_field_pattern` | a literal pattern on a ghost field |
| `refuse_ghost_field_constructor` | a constructor pattern on a ghost field, in a datatype that would be an enum |
| `refuse_selective_checking` | `{:selective_checking}` |
| `refuse_unknown_attribute` | an attribute the translator does not know, inside a lemma |
| `refuse_axiom` | `{:axiom}` on a lemma |
| `refuse_assume` | an `assume` inside `assert ... by` |
| `refuse_ghost_without_body` | a ghost function without a body |
| `refuse_field_digits` | fields named `0` and `1` |
| `refuse_type_parameter_name` | a let variable with the name of a type parameter of its function, and one with the name of a type parameter of its datatype |
| `refuse_default_order` | a parameter without a default value after one that has a default |
| `refuse_default_mixed` | a positional default next to a `nameonly` parameter, on either side of it |
| `refuse_default_constant` | default values that are not Dart constants, a collection with an element among them |
| `refuse_field_defaults` | the same three on the fields of constructors; the third also on a datatype that is only provided |
| `refuse_default_type_parameter` | an empty collection whose type contains a type parameter as the default value of a parameter, at the top, below the top and inside a constructor call |
| `refuse_default_type_parameter_synonym` | the same with the type parameter behind a type synonym, which is refused as well |
| `refuse_field_default_type_parameter` | an empty collection whose type contains a type parameter as the default value of a field |
| `refuse_accumulator_name` | a parameter and a `let` variable named `acc` in functions that need an accumulator |
| `refuse_match_statement_record` | a `switch` statement on a one-constructor datatype without a last case for the rest |
| `refuse_match_statement_tuple` | the same on a tuple with a string |
| `refuse_match_statement_loop` | the same in a loop, on a tuple with a string |
| `refuse_match_after_test` | a match on a variable after its discriminator |
| `refuse_match_known_paths` | every other way in which Dart learns a constructor before a match, a lambda that is called where it stands among them |
| `refuse_match_after_field_test` | a match on a hidden field after a test or a pattern on it, one with alternatives among them; the same on a hidden field of a hidden field and on one that every constructor has; a match on the owner that tests or binds the field; the same in methods, on a hidden field of `this` |
| `refuse_known_discriminator` | a discriminator that is always true, on a variable and on a hidden field |
| `refuse_unrelated_equality` | an equality that is never true, on a variable, on a hidden field and on what a lambda returns that is called where it stands |
| `refuse_constant_condition` | an `if` on the discriminator of a one-constructor datatype |
| `refuse_duplicate_key` | a map display with one key twice |
| `refuse_bare_constructor_pattern` | a constructor pattern without its arguments |
| `refuse_type_named_get` | a datatype named `get` |
| `refuse_type_named_main` | a constructor class named `main` |
| `refuse_type_named_other` | a datatype, a constructor class and a type parameter named `other` |
| `refuse_type_named_value` | a newtype named `value` |
| `refuse_type_named_private_value` | a private newtype named `value`, which would be `_value` |
| `refuse_type_named_values` | an enum named `values` |
| `refuse_type_named_hash_code` | every kind of type named `hashCode` |
| `refuse_type_named_runtime_type` | the same for `runtimeType` |
| `refuse_type_named_to_string` | the same for `toString` |
| `refuse_type_named_no_such_method` | the same for `noSuchMethod` |

## The runtime package

Generated code imports one package, `dafny_values`, under `packages/dafny_values/`. It depends on
nothing but `dart:core`, and its tests pass on the VM, with dart2js and with dart2wasm.

| API | Is |
|---|---|
| `ValueSeq<T>` | Dafny's `seq<T>`: an immutable sequence, an `Iterable<T>`. `ValueSeq(iterable)`, `ValueSeq.empty()`, `length`, `[]`, `sublist(start, [end])`, `+`, `contains` |
| `ValueSet<T>` | Dafny's `set<T>`: an immutable set, an `Iterable<T>`. `ValueSet(iterable)`, `ValueSet.empty()`, `length`, `contains`, `union`, `intersection`, `difference`, `isSubsetOf` |
| `ValueMap<K, V>` | Dafny's `map<K, V>`: an immutable map. `ValueMap(map)`, `ValueMap.empty()`, `length`, `isEmpty`, `isNotEmpty`, `[]`, `lookup`, `containsKey`, `withEntry`, `keys`, `values`, `entries`, `toMap` |
| `Rational` | Dafny's `real`: an exact, immutable fraction in lowest terms, with `==` and `hashCode` by value. `Rational(numerator, denominator)`, `Rational.fromBigInt`, `Rational.fromInt`, `Rational.fromDouble`, `+`, `-`, `*`, `/`, `<`, `<=`, `>`, `>=`, `floor`, `isInteger`, `toBigInt`, `toDouble` |
| `ValueString` | Dafny's `string` with `--code-points`: an immutable string of Unicode scalar values, with `==` and `hashCode` by content. Generated code uses `ValueString(text)`, `ValueString.fromCodePoints(numbers)`, `ValueString.empty()`, `+`, `length`, `isEmpty`, `isNotEmpty`, `[]`, `sublist`, `contains`, `isPrefixOf` and `isProperPrefixOf`; the [README](../packages/dafny_values/README.md#text) has the rest |
| `NegativeZeroInt.withoutNegativeZero` | an `int` with JavaScript's negative zero made plain; see [Negative zero](#negative-zero) |
| `EuclideanInt.euclideanDiv`, `EuclideanBigInt.euclideanDiv` | Dafny's `/` on `int` and on `BigInt` |

All three collections have `==` and `hashCode` by content, cache their hash, and iterate in
insertion order. The three `empty` constructors are `const`, so that an empty collection can be a
default value; a value made by one keeps no hash, because computing it takes constant time. `ValueSeq.+` shares the storage of the sequence it starts from, so a loop that adds to its own last
result takes amortised constant time per element; it copies, and is linear in the size of the
result, when that sequence was already continued by another. `ValueSeq.sublist` is a view and
copies nothing. Adding a new element with `ValueSet.union`, or a new key with `ValueMap.withEntry`,
follows a short path through a trie and does not copy the rest when it adds to the last result of a
loop; a second addition to the same set or map copies the order of its elements once. `union` pays
that path for each element of its right operand. `withEntry` of a key that is present,
`intersection` and `difference` are linear in the size of the collection they start from.

Why the name: it says what the package holds, the value types of translated Dafny, to someone who
finds it on pub.dev. It is not `dafny_runtime`, the name Dafny's own complete runtimes use, because
this package serves a subset and is not Dafny's.

## What a Dart caller must know

- **Build collections from Dart ones.** `ValueSeq<String>(list)`, `ValueSet<String>(iterable)`,
  `ValueMap<String, Entry>(map)`. Each copies, except that a `ValueSeq` or `ValueSet` of exactly the
  same type is returned as it is, which is safe because it is immutable. Go back with `toList()`,
  `toSet()` and `toMap()`.
- **A double converts in exactly and out with one rounding.** `Rational.fromDouble(d)` keeps the
  number that the double holds, so `Rational.fromDouble(0.1)` is not one tenth; write that as
  `Rational(BigInt.one, BigInt.from(10))`. NaN and the infinities throw an `ArgumentError` at the
  conversion. `r.toDouble()` rounds once, to the nearest double.
- **Text converts at the boundary of a library made with `--code-points`.** Its header says
  `// Strings: code points`. Pass `ValueString(text)`, which throws a `FormatException` on a lone
  surrogate; call Dart's `toWellFormed()` first to replace those. Go back with `toString()`. A
  `ValueString` never equals a `String`.
- **A character comes out as an int.** Where the Dafny result is a `char`, the Dart is its Unicode scalar
  value, and `String.fromCharCode(c)` makes text of it. No public function takes one: pass a string.
- **Elements must be values.** Put numbers, `Rational`, strings, booleans, enums, records, generated
  classes and the three collections inside a collection. A Dart `List` inside a `ValueSet` compares
  by identity and breaks the equality the verified code relies on.
- **Name the type arguments the signature names.** A `ValueSeq<Some<int>>` passed where the
  signature says `ValueSeq<Option<int>>` is accepted by Dart's static types and can fail at run
  time when the function adds a `None` to it. Rebuild it with the wider type first:
  `ValueSeq<Option<int>>(items)`.
- **A method can check its argument when it runs.** Dart's class generics are covariant, so a method with a
  parameter of a type parameter of its class, such as `getOr(T fallback)` of `Result<T>`, checks that
  argument at run time. On an upcast value, a `Result<String>` held as a `Result<Object>`, `r.getOr(1)`
  passes the static types and throws a `TypeError`. A function of the module, `getOr<T>(r, 1)`, does not
  have the check. The translator writes nothing to avoid it, because the author chose a method; an author
  who does not want the check writes a function of the module or a static function.
- **The library needs Dart 3.13 or later**, and it exports the runtime types that its own
  signatures use, `Rational` among them. The other names of the runtime package need a dependency
  on `dafny_values`.
- **Parameters are named and optional as the Dafny declares them.** A default value in a signature
  is the Dafny default.
- **A bounded newtype checks once.** `Rate(250)` throws a `RangeError`; a `Rate` in hand is in
  range. Casting an `int` to the extension type, or calling a function through `dynamic`, skips the
  check and is the caller's own risk.
- **A revealed datatype can be built by hand.** Its constructor is public. Whatever a lemma proves
  about the values that a function of the library returns does not hold for a value a caller puts
  together. A datatype that is only provided cannot be built, read or matched by a caller: its values
  come from the functions of the library, and so do the answers about them.
- **A nullable type argument loses a present null.** On a datatype marked `{:dart_nullable}`, a caller who
  gives the type parameter a nullable type, as in `Option<String?>`, loses the difference between
  `Some(null)` and `None`: `orNull` is null for both, and `fromNullable(null)` is `None`.
- **A map lookup does not return null.** `m[k]` throws for a missing key; `m.lookup(k)` returns
  null.
- **Some recursion uses the Dart stack.** A function that became a loop takes an input of any
  length. A function that still calls itself can overflow the stack on a large input, and its doc
  comment says so: `Recursive: a large input can overflow the stack.` A function that calls such a
  function does not repeat the note, and functions that call each other in a cycle have none.
- **Adding to a set or a map is cheap, and other changes are not.** A function that adds one new
  element or key per step to its own last result does not copy the rest, for a set and a map as for
  a sequence. Replacing the value under a key, `intersection` and `difference` are linear in the
  size of the collection, so a function that does one of them once per step can take quadratic time.

## Deferred

These are in or near the subset and have a clear Dart, but no golden case yet. Each stays a
refusal until a case covers it.

- A `let` in expression position, and a `let` with a constructor pattern.
- A literal pattern of type `int`, `nat` or `real`.
- A newtype over `real`.
- A dot on a field that only some constructors have, and datatype update `d.(f := e)`.
- Unnamed constructor fields, ghost constructors, constructors with more than 19 fields.
- The members of a newtype, and constants and methods with statements in a datatype.
- Module-level constants, subset types other than `nat`, type synonyms with type parameters.
- A default value of type `int`, `nat` or `real`, a collection with elements or a tuple as a default value.
- Nested modules, abstract modules and refinement.
- Sequence update `s[i := v]` and sequence prefix comparison; the set comparisons `<`, `>=`, `>`
  and `!!`; `m.Values`, `m.Items`, map merge and map subtraction.
- With `--code-points`: `+` and `-` on characters, a string as the range of a quantifier or a set
  comprehension, a string literal as a pattern, and a string as a default value.
- Quantifiers with several variables or with a range after `|`; map comprehensions.
- Sequence construction, `seq(n, f)`.
- The empty tuple.

Some simplifications are not refusals and may be revisited.

- A union of sets with the call on the left, an accumulator over a `real` and an accumulator over a
  bounded newtype stay recursive.
- The note `Recursive: ...` is on the function that calls itself only. Its callers, and functions
  that call each other in a cycle, have none.
- A generated call writes out an argument that the Dafny call left to its default.
- Rewriting string `+` as interpolation and writing characters outside ASCII unescaped are
  possible refinements of the output; neither changes what it computes.
