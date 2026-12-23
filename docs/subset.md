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
9. [if, let and the shape of a body](#if-let-and-the-shape-of-a-body)
10. [match](#match)
11. [Booleans and equality](#booleans-and-equality)
12. [Integers](#integers)
13. [Strings](#strings)
14. [Sequences, sets and maps](#sequences-sets-and-maps)
15. [Quantifiers and set comprehensions](#quantifiers-and-set-comprehensions)
16. [Tuples](#tuples)
17. [Type arguments](#type-arguments)
18. [Erasure](#erasure)
19. [What must be proved](#what-must-be-proved)
20. [Doc comments](#doc-comments)
21. [Layout and parentheses](#layout-and-parentheses)
22. [Refusals](#refusals)
23. [Golden cases](#golden-cases)
24. [The runtime package](#the-runtime-package)
25. [What a Dart caller must know](#what-a-dart-caller-must-know)
26. [Deferred](#deferred)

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
- A file made with `--no-verify` has one more line after `Dafny`:
  `// NOT VERIFIED: the proof was skipped with --no-verify`. `tool/generate.sh` fails when a file
  under `examples/` or `packages/` has it.
- There is no timestamp, no absolute path and no host name, so translating the same source twice
  gives the same bytes. CI regenerates every committed file and fails on a difference.
- The `ignore_for_file` line is always the same. It names the one lint of
  `package:lints/recommended` that the output does not follow: the translator turns Dafny's string
  `+` into Dart's string `+` and does not rewrite it as interpolation. There are no further ignores.
  The output is otherwise clean under the memento house lints, as long as the Dafny does not ask for
  something they report: a type name that starts with a small letter, a `+` between two string
  literals, or a private function that nothing uses.

After the header come, each followed by a blank line and each only when it applies:

1. The library doc comment and `library;`. It exists when one module is the only top-level
   declaration of the source file and that module has a doc comment.
2. `import 'package:dafny_values/dafny_values.dart';`. It exists when the file uses the runtime
   package: a sequence, a set, a map or a division. An unused import would be an analyzer warning.
3. The declarations. Modules come in the order in which Dafny compiles them, which puts a module
   after the modules it imports. Inside a module the declarations keep their source order, types
   and functions interleaved as written.

`tool/translate.sh` runs `dart format` on the result. The golden cases are in `dart format` form,
so the translator does not need to break lines or indent. It does need to get right what the
formatter leaves alone; see [Layout and parentheses](#layout-and-parentheses).

## Names

Dart names follow Dart conventions, so that the output reads as Dart.

| Dafny | Dart | Example |
|---|---|---|
| function, predicate | lowerCamel | `BuildGraph` becomes `buildGraph` |
| datatype, newtype, type synonym, type parameter | unchanged | `Entry` stays `Entry` |
| constructor that becomes a class | unchanged | `Some` stays `Some` |
| constructor that becomes an enum value | lowerCamel | `Red` becomes `Light.red` |
| parameter, field, let variable, pattern variable, quantifier variable | unchanged | `slug` stays `slug` |

**lowerCamel.** The leading run of uppercase letters is lowered. When that run is longer than one
letter and a lowercase letter follows it, the last letter of the run stays uppercase, because it
starts the next word. `ForceOf` becomes `forceOf`, `URLOf` becomes `urlOf`, `ID` becomes `id`, `X`
becomes `x`, and `IsHTTPS` becomes `isHTTPS`.

**Primes.** A `'` in a Dafny name becomes `Prime`: `names'` becomes `namesPrime`. A `?` in a name
is refused, and so is a name that starts with a digit, which Dafny allows for fields, constructors
and functions.

**Main.** A function whose Dart name would be `main` becomes `main_`. A Dart library with a
top-level `main` is a program, and the analyzer restricts its parameters.

**Types named get or main.** A type, a type parameter or the class of a constructor whose Dart name
would be `get` or `main` is refused. Dart reads a field of type `get` as a getter, and a top-level
`main` must be a function. A function, a field, a variable or an enum value may have either name.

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
  ValueSeq ValueSet ValueMap EuclideanInt EuclideanBigInt NegativeZeroInt`.
- For a datatype field only, the members every Dart object has: `hashCode runtimeType toString
  noSuchMethod`.

**Local names and library names.** In Dafny a variable `edges` and a function `Edges` never meet.
In Dart both are `edges`, and the variable would hide the function. A parameter, let variable,
pattern variable or quantifier variable whose Dart name equals the Dart name of a top-level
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

**The mapping must be injective.** After these rules, two different declarations of the library with
the same Dart name are refused, and so are two different variables of one function with the same
Dart name. A variable with the name of a type parameter of its function is refused as well: it would
hide the type from the code below it. All top-level Dart names share one namespace, across modules:
functions, types and the constructors that become classes. Enum values and fields are checked within
their type. `Local` as a constructor of two datatypes is refused, because both would be `class
Local`.

**Shadowing.** A let variable, pattern variable or quantifier variable with the name of another
variable in scope is refused. Dart does not allow two variables of one name in one block, and the
translator does not invent names.

Why: lowerCamel functions are what a Dart reader expects and what the analyzer's lints ask for.
Refusing collisions instead of numbering them keeps every Dart name predictable from its Dafny
name.

Cases: `naming`, `naming_main`, `naming_members`, `datatype_recursive` (a pattern variable named
like a function), `refuse_name_collision`, `refuse_shadowing`, `refuse_field_digits`,
`refuse_type_parameter_name`, `refuse_type_named_get`, `refuse_type_named_main`.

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
every module of the file can still use it. `provides` and `reveals` both make a declaration
public; Dart has no way to show a type and hide its constructors that is worth the extra shape.

**A public function must be total.** The translator refuses

- a `requires` clause on a public function, and
- a parameter of a public function whose type contains `nat`. "Contains" looks through type
  arguments, tuple components, type synonyms and the fields of the datatypes it meets, at any
  depth. A Dart caller could pass `BigInt.from(-1)` where the proof assumed `0 <= n`.

A bounded newtype is allowed in a public parameter. Its Dart type can only be made through a
constructor that checks the range; see [Bounded newtypes](#bounded-newtypes). Result types are
never restricted.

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

Cases: `erasure`, `modules`, `exports_extend`, `refuse_public_requires`, `refuse_nat_parameter`.

## Types

| Dafny | Dart |
|---|---|
| `bool` | `bool` |
| `int`, `nat` | `BigInt` |
| a bounded `newtype N` | `N`, an extension type over `int` |
| `string`, `seq<char>` | `String` |
| `seq<T>` | `ValueSeq<T>` |
| `set<T>` | `ValueSet<T>` |
| `map<K, V>` | `ValueMap<K, V>` |
| `(A, B)`, `(A, B, C)`, ... | the record `(A, B)`, `(A, B, C)`, ... |
| `datatype D<T>` | `D<T>`: an enum, a final class or a sealed class |
| `type S = T` | `S`, a typedef |
| a type parameter `T` | `T` |

Every other type is refused: `real`, `char` outside `seq<char>`, bitvectors, `ORDINAL`,
`multiset`, `iset`, `imap`, arrays, classes, traits, function types, subset types other than
`nat`, abstract types and codatatypes.

`char` is refused even as a type argument, which also stops a generic function over `seq<T>` from
being given a string: `seq<char>` is `String` in Dart and not a `ValueSeq`.

## Datatypes

Dafny compares datatype values by structure, so every class the translator emits has `==`,
`hashCode` and `toString` that follow its fields. All fields are `final` and all constructors are
`const`. The shape depends on the constructors.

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
  Light.red => Light.green,
  Light.amber => Light.red,
  Light.green => Light.amber,
};

bool isRed(Light light) => light == Light.red;
```

A constructor is `Light.red`, a pattern is `Light.red`, and a discriminator `light.Red?` is
`light == Light.red`, or `light != Light.red` under a negation.

Why: an enum is what a Dart author would write, its equality is already structural, and a `switch`
over it is checked for exhaustiveness.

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
final class Label {
  const Label(this.name, this.pinned);

  final String name;

  final bool pinned;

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

Any other datatype becomes a `sealed class` named after the type, with a `const` constructor and
nothing else, and one `final class` per constructor that extends it.

```dafny
datatype Status = Accepted | Rejected | Superseded(successor: Target)
```

```dart
sealed class Status {
  const Status();
}

final class Accepted extends Status {
  const Accepted();

  @override
  bool operator ==(Object other) => other is Accepted;

  @override
  int get hashCode => (Accepted).hashCode;

  @override
  String toString() => 'Accepted()';
}

final class Superseded extends Status {
  const Superseded(this.successor);

  final Target successor;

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

### The members of a class

The members come in this order, with one blank line between them.

1. The `const` constructor. Its parameters are positional, in Dafny's order, as `this.field`.
2. For a sealed parent only: one abstract getter for each shared field (see below).
3. The fields, each `final`. A field that implements a shared getter has `@override` above it.
4. `==`. It tests `other is C` and then compares every field with `==`, in order, joined by `&&`. A
   field named `other` is compared as `other.other == this.other`.
5. `hashCode`. It is `Object.hash(C, f1, f2, ...)`, and `(C).hashCode` when there are no fields.
6. `toString`. It is the Dart class name, then the fields in parentheses, separated by `, `. A
   class without fields prints as `C()`.

`C` in `Object.hash` and in `toString` is the Dart class name without type arguments.

Every constructor field must have a name; a constructor with an unnamed field is refused. A
constructor with more than 19 compiled fields is refused, because `Object.hash` takes 20
arguments.

### Generic datatypes

Type parameters carry over to the sealed class and to every subclass, including a subclass that
does not use them.

```dafny
datatype Option<T> = None | Some(value: T)
```

```dart
sealed class Option<T> {
  const Option();
}

final class None<T> extends Option<T> {
  const None();

  @override
  bool operator ==(Object other) => other is None<Object?>;

  @override
  int get hashCode => (None).hashCode;

  @override
  String toString() => 'None()';
}

final class Some<T> extends Option<T> {
  const Some(this.value);

  final T value;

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

A constructor call lists its arguments in order. A call to a constructor of a generic datatype
names its type arguments; see [Type arguments](#type-arguments). A constructor without arguments
is called with `const` when its type arguments contain no type parameter: `const Rejected()`,
`const None<String>()`, but `None<T>()` inside a function that is generic in `T`.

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
sealed class Target {
  const Target();

  String get text;
}

final class Local extends Target {
  const Local(this.text);

  @override
  final String text;
  // ...
}

String textOf(Target target) => target.text;
```

A field that only some constructors have is refused when read with a dot. Read it with `match`.
Dafny would accept `status.successor` after proving `status.Superseded?`; Dart has no such proof,
and the alternatives are a cast at every use or a getter that can fail.

### Discriminators

On a sealed class, `e.C?` is `e is C`, and `e is C<A>` with the type arguments of `e`'s type when
the datatype is generic. Under a negation it is `e is! C`. On an enum it is `e == D.c`. On a
datatype with one constructor it is `true`.

Cases: `datatype_enum`, `datatype_record`, `datatype_sealed`, `datatype_generic`,
`datatype_recursive`, `probe`, `refuse_partial_field`.

## Bounded newtypes

A `newtype` over `int` whose constraint is a range within ±(2^53−1) becomes a Dart **extension
type** over `int`.

```dafny
/** A whole percentage, which may be negative. */
newtype Rate = r: int | -100 <= r < 101
```

```dart
/// A whole percentage, which may be negative.
extension type Rate._(int _value) implements int {
  /// Creates a [Rate] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `-100 <= value <= 100`.
  Rate(int value)
    : this._(RangeError.checkValueInInterval(value, -100, 100, 'value'));
}
```

The doc comment on the constructor is generated, with the type name and the inclusive bounds
filled in.

- At run time a `Rate` is an `int`. An extension type costs nothing, on the VM and on the web.
- `implements int` makes a `Rate` usable wherever Dart wants an `int`: it compares, prints and
  does arithmetic as one.
- The public constructor checks the range. It is the only way for hand-written Dart to make a
  `Rate`, short of a deliberate cast.
- The private constructor `Rate._` does not check. Only generated code calls it, for values that
  Dafny proved to be in range.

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

Cases: `integers_bounded`, `probe`, `match_patterns`, `lengths`, `docs` (a `witness` clause),
`refuse_newtype_constraint`, `refuse_newtype_wide`.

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
function. A predicate returns `bool`. Parameters are positional and keep their order and names.
Type parameters carry over; type characteristics are dropped. A named result
(`function F(): (r: int)`) is just its type. Recursion is ordinary Dart recursion.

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

A call lists the compiled arguments in the order of the parameters, also when the Dafny names them:
`Join(second := "y", first := "x")` is `join('x', 'y')`. The same goes for constructors. A call to a
generic function names its type arguments: `getOr<String>(found, '')`.

Refused: a function without a body, a function by method, a `reads` clause, a default parameter
value, a `nameonly` parameter (also on a constructor), a function declared inside a datatype or
newtype, a method, and a module-level `const`.

Declarations outside any module are in Dafny's default module and translate like any other.
Imports produce nothing, opened or renamed, because everything is in one library; `Slugs.Join(x)`
is `join(x)`.

Cases: every case with `expected.dart`; `strings` has no module; `modules` has two; `imports`,
`includes`, `arguments`, `refuse_nameonly`.

## if, let and the shape of a body

Dart has no `let` expression. A Dafny `var x := e; body` therefore becomes a `final` declaration,
which is a statement, and a function whose body needs statements gets a block body.

**Which bodies need a block.** Call an expression *plain* when it is not a `let`, an `if` or a
`match`. An expression *needs statements* when it is

- a `let`, or
- an `if` with a branch that is not plain, or
- a `match` with a case body that needs statements.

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
call that the *statement position*.

- A `let` in statement position becomes one `final` per variable, in order, each with its type
  written out. The body of the `let` follows in statement position.
- An `if` in statement position becomes `if (c) { ... }` with the `then` branch inside the braces
  in statement position. The `else` branch follows after the closing brace, in statement position,
  with no `else` keyword. A chain of `else if` so becomes a run of early returns.
- A `match` in statement position becomes a `switch` statement when it needs statements, each case
  body in statement position. Otherwise it is returned as a `switch` expression.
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

- `var a, b := e1, e2;` becomes two `final` declarations in order.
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
| a constructor of an enum, `Red` | `Light.red` |
| the constructor of a one-constructor datatype | an object pattern on the class |
| a literal `true`, `"text"`, or an integer of a bounded newtype | the same literal |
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
  Named(name: 'main', light: Light.red) => 'main is red',
  Named(:final name, light: Light.red) => name,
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

Cases: `match_patterns`, `datatype_generic` and `datatype_recursive` (nested patterns), `tuples`,
`let_if` and `match_statements` (statement form), `ghost_field_patterns`, `refuse_missing_case`,
`refuse_int_literal_pattern`, `refuse_ghost_field_pattern`, `refuse_ghost_field_constructor`,
`refuse_match_statement_record`, `refuse_match_statement_tuple`, `refuse_bare_constructor_pattern`.

### What Dart knows already

After `option is Some<T>`, Dart gives the variable `option` the type `Some<T>`. A `None()` case is then
dead code to the analyzer, and a `switch` statement no longer counts as complete. The translator
follows what Dart learns and refuses

- a `match` on a value whose constructor Dart knows: a variable after `option.Some?`, a variable
  inside a case of an outer `match` on it, or a constructor call as in `match Some(x)`;
- a discriminator that Dart knows to be true, as the second one in `o.Some? && (b || o.Some?)`;
- an `==` or `!=` between values of two constructors that Dart knows to be different;
- a condition that is always the same, in an `if` or in front of `&&`, `||` or `==>`, when it cuts
  code off.

Dart learns from a discriminator through `if`, `&&`, `||`, `==>`, `!`, the conditions of a
comprehension and a `var` that holds the test. A failed test teaches it nothing, so
`if o.None? then ... else match o ...` is accepted.

Use one `match` instead of the test. Where the test has to stay, a new variable starts afresh:

```dafny
if !option.Some? then "none"
else
  var again := option;
  match again
  case None => "none"
  case Some(text) => text
```

Cases: `match_known_constructor`, `refuse_match_after_test`, `refuse_match_known_paths`,
`refuse_known_discriminator`, `refuse_unrelated_equality`, `refuse_constant_condition`.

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
records, the generated classes and the three runtime collections.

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

#### Negative zero

Compiled to JavaScript, a Dart `int` is a double, and `-a` for a zero `a` and `0 * -5` are `-0.0`.
That equals `0`, so Dafny code cannot tell, but it prints as `-0.0` and `compareTo` puts it below
`0`. The generated code never makes one.

- A negation is written `0 - a`, which is a plain zero for a zero `a`.
- A result that may be a negative zero because of a product goes through `withoutNegativeZero` from
  the runtime package. A product needs it unless the range of the newtype has no negative values or
  one factor is a positive literal. A sum needs it only when both sides do, and a difference only
  when its left side does, so `a * b + 1` stays as it is.

Adding `0` would read better and does not work: the compiler to JavaScript removes it.

### int and nat: BigInt

| Dafny | Dart |
|---|---|
| `0`, `1`, `2` | `BigInt.zero`, `BigInt.one`, `BigInt.two` |
| another literal within ±(2^53−1), such as `12` or `-5` | `BigInt.from(12)`, `BigInt.from(-5)` |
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
- `x as int` where `x` has a bounded newtype type.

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

Dafny proves that every conversion to a newtype is in range, so none of them checks. Every other
conversion, and every type test with `is`, is refused.

Cases: `integers_bounded`, `integers_big`, `lengths`, `negative_zero`, `newtype_ranges`.

## Strings

A Dafny `string` is a Dart `String`.

Supported: literals, `==`, `!=`, concatenation with `+`, and a string literal as a `match` pattern.
The empty display `[]` of type `string` is `''`. Concatenation is allowed because it means the same
in both languages: joining two sequences of Unicode scalar values and joining their UTF-16 encodings
give the same string.

Refused: `|s|`, `s[i]`, slices, `c in s`, and the prefix comparisons `<` and `<=`. Dafny counts
Unicode scalar values and Dart counts UTF-16 code units, so a length or an index would mean
different things. `char` is refused altogether. The translator needs Dafny's default
`--unicode-char` setting.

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

Why escape everything outside ASCII: the generated file stays plain ASCII whatever the source
holds, so a diff never hides a look-alike or an invisible character. The cost is that text in
other scripts is unreadable in the Dart; it stays readable in the Dafny.

Cases: `strings`, `strings_empty`, `refuse_string_length`, `refuse_char`.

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
| `[]` | `ValueSeq<T>.empty()` |
| `[a, b]` | `ValueSeq<T>([a, b])` |
| `\|s\|` | `s.length`; see [Lengths](#lengths-and-other-integers-that-stay-native) |
| `s[i]` | `s[i]` |
| `s[i..]` | `s.sublist(i)` |
| `s[..j]` | `s.sublist(0, j)` |
| `s[i..j]` | `s.sublist(i, j)` |
| `s + t` | `s + t` |
| `x in s`, `x !in s` | `s.contains(x)`, `!s.contains(x)` |
| `s == t` | `s == t` |

A slice is a view on the same storage, so a recursive function that peels `s[1..]` does constant
work per step and not a copy.

### set

| Dafny | Dart |
|---|---|
| `{}` | `ValueSet<T>.empty()` |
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
| `map[]` | `ValueMap<K, V>.empty()` |
| `map[k := v, l := w]` | `ValueMap<K, V>({k: v, l: w})` |
| `m[k]` | `m[k]` |
| `k in m`, `k !in m` | `m.containsKey(k)`, `!m.containsKey(k)` |
| `m[k := v]` | `m.withEntry(k, v)` |
| `m.Keys` | `m.keys`, a `ValueSet<K>` |
| `\|m\|` | `m.length` |
| `m == n` | `m == n` |

A display that has one constant key twice is refused, because Dart reports it: a string, a `bool`, a
constructor without fields, or a tuple of those.

`m[k]` returns `V` and never null, unlike Dart's `Map`. Dafny proved the key is present.

### Order

Dafny's sets and maps have no order, and nothing in the compiled subset can observe one. Dart code
can, by iterating or printing. The runtime collections iterate in **insertion order**: the order
of the literal, of the source of a comprehension, or of the left operand and then the right. It
never depends on hash codes, so one program gives one order on every run and every platform. Two
equal sets built in different orders may iterate differently; they are still equal and hash alike.

Cases: `sequences`, `sets`, `maps`, `lengths`, `refuse_duplicate_key`.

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

Refused: a quantifier without a collection, such as `forall i :: 0 <= i < |s| ==> P`; more than
one bound variable; a `forall` or `exists` with a further range after `|`; a bound variable whose
declared type is narrower than the element type; map comprehensions; `seq(n, f)`.

Why this form only: it is the one form whose Dart is obviously the same computation. The body of a
quantifier is expression position, so it cannot hold a `let`.

Cases: `quantifiers`, `quantifier_ranges`, `match_known_constructor`, `tuples`, `modules`, `refuse_unbounded_quantifier`.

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
- every call to a generic function: `getOr<String>(found, '')`;
- every collection it builds: `ValueSeq<String>([a, b])`, `ValueMap<String, Entry>.empty()`;
- every `is` test on a generic datatype: `option is Some<T>`;
- and it writes the type of every `final`.

Patterns carry none, because Dart fills them in from the type being matched.

Types that the author wrote, in parameters, results, fields and synonyms, keep type synonyms as
written. Types that the translator derives, which are all the ones in the list above, have
synonyms fully expanded, so the output does not depend on how Dafny's inference happened to name
a type.

Why: `None()` on its own is `None<dynamic>` to Dart, and `flag ? None() : Some(1)` without help is
an `Object`. Explicit arguments cost a few characters and remove the question.

Cases: `datatype_generic`, `let_if`, `modules`.

## Erasure

Dafny decides what is ghost, and the translator drops exactly that.

| Dafny | In the Dart |
|---|---|
| `lemma`, `ghost function`, `ghost predicate` and other ghost declarations, in a module or inside a datatype | nothing |
| `least predicate`, `greatest predicate`, `twostate predicate` | nothing; Dafny makes them ghost |
| the mark `older` on a parameter | nothing; the parameter stays |
| `requires`, `ensures`, `decreases`, `witness` | nothing |
| a `ghost` parameter | absent from the function and from every call |
| a `ghost` field | absent from the class, its constructor, `==`, `hashCode` and `toString` |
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
- **Only attributes that steer the verifier.** They say how it splits its work, how long it may take
  and what it instantiates, and they leave no trace in the Dart: `autoRevealDependencies`,
  `contradiction`, `disableNonlinearArithmetic`, `error`, `focus`, `fuel`, `induction`,
  `inductionTrigger`, `isolate_assertions`, `opaque`, `priority`, `resource_limit`, `rlimit`,
  `split_here`, `subsumption`, `tailrecursion`, `timeLimit`, `timeLimitMultiplier`, `transparent`,
  `trigger`, `vcs_max_cost`, `vcs_max_keep_going_splits` and `vcs_max_splits`.

Every other attribute is refused, on any declaration, parameter, statement or expression. Some turn
proof obligations into assumptions: `{:verify false}`, `{:only}`, `{:axiom}` and
`{:selective_checking}`, the last without any warning from Dafny. Some change what compiled code
means: `{:extern}`, `{:compile}` and `{:nativeType}`. An attribute written `@Name` is refused too;
write `{:name}`.

Two things are outside these checks. `--no-verify` skips the proof altogether; it is for tests of
the translator, and the header of the Dart then says that it is not verified. `tool/translate.sh`
takes a `.dfy` file and no project file, which could bring that option along. And a proof is only as good as its specification, which a person has to read.

Cases: `opaque_functions`, `docs_members`, `includes`, `refuse_extern`, `refuse_selective_checking`,
`refuse_unknown_attribute`, `refuse_axiom`, `refuse_assume`, `refuse_ghost_without_body`, and the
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
| a field | the field of the class |
| a newtype, a type synonym | the extension type, the typedef |
| a function, a predicate | the function |

The doc comment of a one-constructor datatype is the datatype's; its constructor's is dropped. A
shared field's abstract getter carries the doc comment of that field in the first constructor.

**References.** A bracketed Dafny name `[Name]` is rewritten to the Dart name when it names
exactly one translated top-level declaration or enum value of the library: `[BuildGraph]` becomes
`[buildGraph]` and `[Keep]` becomes `[Verdict.keep]`. Anything else in brackets stays as written,
which is right for parameters and fields.

```dafny
/** What to do with [item]: [Keep] it until it is [Finished]. */
function Judge(item: Item): Verdict { if IsDone(item) then Discard else Keep }
```

```dart
/// What to do with [item]: [Verdict.keep] it until it is [Finished].
Verdict judge(Item item) => isDone(item) ? Verdict.discard : Verdict.keep;
```

The translator writes no other comments, apart from the header and the fixed doc comment on the
constructor of an extension type.

Cases: `docs`, `docs_members`, `probe`, `erasure`.

## Layout and parentheses

`dart format` fixes indentation, line breaks and trailing commas. It keeps blank lines, braces,
parentheses and the choice between `=>` and a block exactly as it finds them, so the translator
must write those as the cases have them.

- **Blank lines.** One blank line after the header, after `library;`, after the import, between
  top-level declarations and between the members of a class. None inside a function body, none
  between the cases of a `switch`, none between enum values without doc comments. An enum value
  with a doc comment has a blank line before it unless it is the first.
- **Enums.** An enum with a doc comment on any value has one value per line. `dart format` lays
  out the others.
- **Braces.** Every `if` statement has braces.
- **Bodies.** `=>` or a block as [if, let and the shape of a body](#if-let-and-the-shape-of-a-body)
  says.
- **Strings.** Single quotes.

**Parentheses** come from the Dafny tree and Dart's precedence, never from the parentheses the
author typed. From tightest to loosest, the Dart the translator writes has: a name, literal, call,
index, member access or constructor call; prefix `-` and `!`; `*` and `%`; `+` and `-`; the
comparisons `<`, `<=`, `>`, `>=`, `is` and `is!`; `==` and `!=`; `&&`; `||`; and the conditional
`?:`.

- An operand that binds looser than its operator is parenthesized: `(a || b) && c`.
- A right operand that binds exactly as tight as its operator is parenthesized, so the Dart keeps
  the shape of the Dafny tree: `a - (b - c)`, `!a || (!b || c)`.
- An operand of `==` or `!=` that is itself a comparison or an equality is parenthesized:
  `(x == y) == (y == z)`.
- The receiver of a method call, and the operand of a prefix operator, is parenthesized unless it
  is in the tightest group: `(i + BigInt.one).toInt()`, `!(a || b)`.
- A conditional is parenthesized as an operand, as a condition and as a `then` branch. It is not
  parenthesized as an `else` branch, an argument or an element.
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
- The position is the name of a refused declaration, the clause or parameter for a refusal about a
  signature, the attribute or the `assume` itself, and Dafny's own position for a refused expression
  or pattern. A refused type is reported where it is written, or at the expression that has it when
  nobody wrote it. A name collision is reported at the later of the two declarations, and shadowing
  at the inner variable.

**Refusals do not cascade.** A refused declaration is reported once, and its signature, members
and body are not examined. A refused expression is reported once, and its subexpressions are not
examined. A use of a refused declaration is not reported again. The translator does report every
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
| `newtype 'N': its base type is not int` | only integer newtypes are compiled |
| `newtype 'N': its constraint is not a range` | the constraint must bound the variable between two integer literals |
| `newtype 'N': its range is not within` -9007199254740991 and 9007199254740991 | a Dart int is exact only there on the web |
| `newtype 'N': it has members` | deferred |
| `constant 'N'` | deferred; write a function without parameters |
| `function 'N'` | it has no body, is a function by method, has a `reads` clause, a default parameter value or a `nameonly` parameter, or is a member of a type |
| `lemma 'N'` | it has no body |
| `module 'N'` | it is abstract, refines another module, or is nested in another module |
| `attribute {:a} on 'N'`, `attribute @A on 'N'` | it is not one of the attributes that only steer the verifier; `N` is the innermost declaration around it |
| `assume statement on 'N'` | it leaves something unproved |
| `name 'X'` | two declarations or two variables would share the Dart name `X`, a variable has the name of a type parameter, a type is named `get` or `main`, or the name contains `?` or starts with a digit |
| `field of constructor 'C'` | the field has no name, a default value or a `nameonly` mark, or the constructor has more than 19 fields |
| `ghost constructor 'C'` | erasing it would change the datatype's shape |
| `requires clause on public function 'N'` | a function that Dart can call must be total |
| `parameter 'p' of public function 'N'` | its type contains the subset type `nat`, which Dart callers could break |
| `variable 'x'` | it has the name of another variable in scope |
| `build` | more than one source file was given, a file of the program was not verified, `--allow-warnings` is on, or `--unicode-char` is off |

### Types

| Phrase | Refused because |
|---|---|
| `type 'real'` | reals are outside the compiled subset |
| `type 'char'` | only whole strings are compiled; Dafny and Dart disagree on what a character is |
| `type 'bv8'` and other bitvectors, `type 'ORDINAL'` | outside the compiled subset |
| `type 'multiset'`, `type 'iset'`, `type 'imap'`, `type 'array'` | outside the compiled subset |
| `type '()'` | deferred |
| `function value` | lambdas, function types and values of them are outside the compiled subset |

A reference type is reported as the `class` or `trait` it names.

### Expressions and patterns

| Phrase | Refused because |
|---|---|
| `string length`, `string index`, `string slice`, `string membership`, `string comparison` | Dafny counts Unicode scalar values and Dart counts UTF-16 code units |
| `function value` | a lambda, a call of a function value, or a function used as a value |
| `quantifier` | only `forall x <- c :: P` and `exists x <- c :: P` over a seq, set or map are compiled |
| `set comprehension` | only `set x <- c \| P :: f` over a seq, set or map is compiled |
| `map comprehension`, `sequence construction` | deferred, or it needs a function value |
| `let-such-that` | its value is whatever satisfies a predicate, and there is no Dart for that |
| `let expression` | a let is compiled only at the start of a function body, a branch or a match case |
| `let pattern` | only a variable or a tuple of variables can be bound by a let |
| `field access 'f'` | the field is not in every constructor of its datatype; use match |
| `datatype update` | deferred; construct the value |
| `sequence update`, `sequence comparison` | deferred |
| `set comparison` | only `<=` and `==` are compiled |
| `map operation` | only lookup, `in`, update, `Keys` and `\|m\|` are compiled |
| `match: no case for constructor 'C'` | Dart needs every case written out |
| `match on a known constructor` | Dart knows the constructor already, so the other cases would be dead code; use one match, or match on a new variable |
| `match in statement position` | Dart does not see that the cases cover the type; let the last case cover the rest, or move the case bodies into functions |
| `discriminator 'C?'` | Dart knows already that it is true |
| `constant condition` | it cuts off a part of the Dart |
| `equality` | Dart knows that the two sides have different constructors |
| `map display` | it has a constant key twice |
| `constructor pattern` | it leaves out the arguments of a constructor with fields |
| `literal pattern` | a literal of type int cannot be a Dart constant pattern; compare with if or match on a bounded newtype |
| `ghost field pattern` | a case cannot test a field that does not exist when the program runs; write `_` or a variable |
| `conversion` | only conversions between int and bounded newtypes are compiled |
| `type test` | `is` is outside the compiled subset |
| `tuple` | it has no components or a ghost component |

## Golden cases

Each directory under `translator/test/cases/` is one case. It holds `input.dfy` and exactly one
of:

- `expected.dart`, the exact bytes the translator must produce for `input.dfy` after
  `dart format`; or
- `expected.refusal`, for an input the translator must refuse. Its directory name starts with
  `refuse_`. Each line is a substring that the output of `dafny build` must contain: the file and line
  of each error, as in `input.dfy(4,`, and one line with the start of the message.

**A case with `expected.dart` passes** when `input.dfy` verifies, the translation succeeds, and
the formatted output equals `expected.dart` byte for byte. Format with the language version of the
cases package, 3.11, because `dart format` follows the language version.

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
cannot be allowed, that a project file is no input, and that unverified Dart says so.

| Case | Covers |
|---|---|
| `probe` | a first end-to-end file: module doc, newtype, sealed class, match, ghost code erased, no import |
| `datatype_enum` | all-nullary datatype as enum; match, equality and discriminator on it; values that are Dart keywords |
| `datatype_record` | one constructor as a final class named after the type; fields, construction, nested pattern, equality |
| `datatype_sealed` | several constructors as a sealed class; nullary subclasses; a field every constructor has; discriminators and their negation |
| `datatype_generic` | generic datatypes and functions; explicit type arguments; `const` on closed nullary constructors; nested patterns |
| `datatype_recursive` | recursive datatypes and functions; nested patterns; a pattern variable that would hide a function |
| `match_patterns` | literal, wildcard, binder, alternative, tuple and nested patterns; unused binders left out |
| `booleans` | `&&`, `\|\|`, `!`, `==>`, `<==`, `<==>`; short-circuit order; negation of a length test |
| `integers_bounded` | newtype ranges, literals, arithmetic, Euclidean `/` and `%`, comparison, conversions |
| `integers_big` | `BigInt` literals of every size, arithmetic, Euclidean `/` and `%`, chained comparison, parentheses |
| `lengths` | `isEmpty` and `isNotEmpty`, native comparisons, indexes and slice bounds, `BigInt.from` where a length is a value |
| `strings` | literals and every escape, equality, concatenation, string patterns; declarations outside a module |
| `sequences` | literals, index, the three slices, `+`, `in`, equality, nesting, recursion that peels the head |
| `sets` | literals, `in`, union, intersection, difference, subset, size, sets of sets |
| `maps` | literals, lookup, `in`, update, `Keys`, size, datatype and sequence keys |
| `let_if` | arrow and block bodies, early returns, typed finals, several bindings, primes, statement-form `switch`, `if` and `match` in expression position |
| `quantifiers` | `forall` and `exists` over a sequence, a set and a map; nesting; the three set comprehension forms |
| `tuples` | record types, construction, `.0`, destructuring let, tuple patterns, tuples in collections |
| `erasure` | ghost declarations, parameters, fields and lets; assert, calc and lemma calls; a private function with a precondition |
| `docs` | doc comments on the module, types, constructors, fields and functions; reference rewriting; `witness` |
| `modules` | two modules in one library; a default export set; private names; type synonyms |
| `naming` | lowerCamel with acronyms, Dart keywords, a parameter that would hide a function, primes |
| `naming_main` | a function named `Main` |
| `naming_members` | names of `Object` members, `other` and `get` as fields |
| `docs_members` | doc comments on fields and on some enum values; attributes that steer the verifier; a named result |
| `match_statements` | nested `switch` statements; an `if` inside a case |
| `quantifier_ranges` | quantifiers and set comprehensions with the range written after a bar |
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
| `exports_extend` | an export set that extends another; a private function with a precondition next to it |
| `ghost_members` | ghost members of a datatype; `least`, `greatest` and `twostate` predicates; `older` |
| `refuse_class` | a class |
| `refuse_method_loop` | a method with a loop |
| `refuse_real` | `real` |
| `refuse_char` | `char` |
| `refuse_string_length` | `\|s\|` on a string |
| `refuse_lambda` | a lambda |
| `refuse_unbounded_quantifier` | a quantifier over an integer range |
| `refuse_newtype_constraint` | a newtype whose constraint is not a range |
| `refuse_newtype_wide` | a newtype whose range reaches 2^53 |
| `refuse_public_requires` | a public function with a precondition |
| `refuse_nat_parameter` | a public function with a `nat` parameter |
| `refuse_extern` | `{:extern}` |
| `refuse_let_such_that` | `:\|` |
| `refuse_let_in_expression` | a let as an operand |
| `refuse_name_collision` | two constructors that would be one Dart class |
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
| `refuse_type_parameter_name` | a let variable with the name of a type parameter |
| `refuse_nameonly` | a `nameonly` parameter |
| `refuse_match_statement_record` | a `switch` statement on a one-constructor datatype without a last case for the rest |
| `refuse_match_statement_tuple` | the same on a tuple with a string |
| `refuse_match_after_test` | a match on a variable after its discriminator |
| `refuse_match_known_paths` | every other way in which Dart learns a constructor before a match |
| `refuse_known_discriminator` | a discriminator that is always true |
| `refuse_unrelated_equality` | an equality that is never true |
| `refuse_constant_condition` | an `if` on the discriminator of a one-constructor datatype |
| `refuse_duplicate_key` | a map display with one key twice |
| `refuse_bare_constructor_pattern` | a constructor pattern without its arguments |
| `refuse_type_named_get` | a datatype named `get` |
| `refuse_type_named_main` | a constructor class named `main` |

## The runtime package

Generated code imports one package, `dafny_values`, under `packages/dafny_values/`. It depends on
nothing but `dart:core`, and its tests pass on the VM, with dart2js and with dart2wasm.

| API | Is |
|---|---|
| `ValueSeq<T>` | Dafny's `seq<T>`: an immutable sequence, an `Iterable<T>`. `ValueSeq(iterable)`, `ValueSeq.empty()`, `length`, `[]`, `sublist(start, [end])`, `+`, `contains` |
| `ValueSet<T>` | Dafny's `set<T>`: an immutable set, an `Iterable<T>`. `ValueSet(iterable)`, `ValueSet.empty()`, `length`, `contains`, `union`, `intersection`, `difference`, `isSubsetOf` |
| `ValueMap<K, V>` | Dafny's `map<K, V>`: an immutable map. `ValueMap(map)`, `ValueMap.empty()`, `length`, `isEmpty`, `isNotEmpty`, `[]`, `lookup`, `containsKey`, `withEntry`, `keys`, `values`, `entries`, `toMap` |
| `NegativeZeroInt.withoutNegativeZero` | an `int` with JavaScript's negative zero made plain; see [Negative zero](#negative-zero) |
| `EuclideanInt.euclideanDiv`, `EuclideanBigInt.euclideanDiv` | Dafny's `/` on `int` and on `BigInt` |

All three collections have `==` and `hashCode` by content, cache their hash, and iterate in
insertion order. `ValueSeq.sublist` is a constant-time view. `ValueSeq.+`, `ValueSet.union` and
`ValueMap.withEntry` copy, so they are linear in the size of the result.

Why the name: it says what the package holds, the value types of translated Dafny, to someone who
finds it on pub.dev. It is not `dafny_runtime`, the name Dafny's own complete runtimes use, because
this package serves a subset and is not Dafny's.

## What a Dart caller must know

- **Build collections from Dart ones.** `ValueSeq<String>(list)`, `ValueSet<String>(iterable)`,
  `ValueMap<String, Entry>(map)`. Each copies, except that a `ValueSeq` or `ValueSet` of exactly the
  same type is returned as it is, which is safe because it is immutable. Go back with `toList()`,
  `toSet()` and `toMap()`.
- **Elements must be values.** Put numbers, strings, booleans, enums, records, generated classes
  and the three collections inside a collection. A Dart `List` inside a `ValueSet` compares by
  identity and breaks the equality the verified code relies on.
- **Name the type arguments the signature names.** A `ValueSeq<Some<int>>` passed where the
  signature says `ValueSeq<Option<int>>` is accepted by Dart's static types and can fail at run
  time when the function adds a `None` to it. Rebuild it with the wider type first:
  `ValueSeq<Option<int>>(items)`.
- **A bounded newtype checks once.** `Rate(250)` throws a `RangeError`; a `Rate` in hand is in
  range. Casting an `int` to the extension type skips the check and is the caller's own risk.
- **A map lookup does not return null.** `m[k]` throws for a missing key; `m.lookup(k)` returns
  null.
- **Recursion uses the Dart stack.** A function that recurses once per element can overflow the
  stack on a very long sequence. The translator does not yet turn tail calls into loops.
- **Copying costs.** A function that appends one element per step, or updates a map once per
  step, is quadratic in the size of its result.

## Deferred

These are in or near the subset and have a clear Dart, but no golden case yet. Each stays a
refusal until a case covers it.

- A `let` in expression position, and a `let` with a constructor pattern.
- A literal pattern of type `int` or `nat`.
- A dot on a field that only some constructors have, and datatype update `d.(f := e)`.
- Unnamed constructor fields, ghost constructors, constructors with more than 19 fields, functions
  declared inside a datatype.
- Module-level constants, subset types other than `nat`, type synonyms with type parameters,
  default parameter values.
- Nested modules, abstract modules and refinement.
- Sequence update `s[i := v]` and sequence prefix comparison; the set comparisons `<`, `>=`, `>`
  and `!!`; `m.Values`, `m.Items`, map merge and map subtraction.
- Quantifiers with several variables or with a range after `|`; map comprehensions.
- The empty tuple.

Two simplifications are not refusals and may be revisited.

- A type that is exported with `provides` only is as public in Dart as one exported with
  `reveals`.
- Rewriting string `+` as interpolation, turning tail calls into loops, and writing characters
  outside ASCII unescaped are possible refinements of the output; none changes what it computes.
