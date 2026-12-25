// A loop that walks a sequence from its front is a for-in loop. The functions after the marked
// line miss one condition each and keep the while form.
module Walks {
  newtype Small = n: int | 0 <= n <= 1000000

  datatype Option<T> = None | Some(value: T)

  /** The last of [names] that is not empty, or [found]. */
  function LastNamed(names: seq<string>, found: string): string {
    if |names| == 0 then found
    else if names[0] == "" then LastNamed(names[1..], found)
    else LastNamed(names[1..], names[0])
  }

  /** The sum of [values]. */
  function Total(values: seq<int>): int {
    if |values| == 0 then 0 else values[0] + Total(values[1..])
  }

  /** [left] less each of [values]. The second parameter changes on each step. */
  function Spend(values: seq<int>, left: int): int {
    if |values| == 0 then left else Spend(values[1..], left - values[0])
  }

  /** Whether no one of [values] is below the one before it, [previous] at first. */
  predicate Rises(values: seq<int>, previous: int, rising: bool) {
    if |values| == 0 then rising
    else Rises(values[1..], values[0], rising && previous <= values[0])
  }

  /** Each of [values] twice as large, in order. */
  function Doubled(values: seq<int>): seq<int> {
    if |values| == 0 then [] else [values[0] * 2] + Doubled(values[1..])
  }

  /** Whether [wanted] is one of [names]. A branch returns without a call. */
  predicate Has(names: seq<string>, wanted: string) {
    if |names| == 0 then false
    else if names[0] == wanted then true
    else Has(names[1..], wanted)
  }

  /** All of [names] in one string. The empty branch comes last. */
  function Joined(names: seq<string>): string {
    if |names| > 0 then names[0] + Joined(names[1..]) else ""
  }

  /** How many [values] there are. No step reads its element. */
  function HowMany<T>(values: seq<T>): nat {
    if |values| == 0 then 0 else 1 + HowMany(values[1..])
  }

  /** How many of [names] are not empty. Only ghost code reads the rest of [names]. */
  function Named(names: seq<string>, ghost before: seq<string>): nat {
    if |names| == 0 then 0
    else
      ghost var size := |names|;
      (if names[0] == "" then 0 else 1) + Named(names[1..], names)
  }

  /** The texts of [options]. One match on the element. */
  function Texts(options: seq<Option<string>>): seq<string> {
    if |options| == 0 then []
    else
      match options[0]
      case None => Texts(options[1..])
      case Some(text) => [text] + Texts(options[1..])
  }

  /** The first text of [options]. A failed test teaches Dart nothing, so the match may follow. */
  function FirstText(options: seq<Option<string>>): string {
    if |options| == 0 then ""
    else if options[0].None? then FirstText(options[1..])
    else
      match options[0]
      case None => ""
      case Some(text) => text
  }

  /** The first text of [options], or nothing if [skip]. The failed test may be one of two. */
  function TextUnless(options: seq<Option<string>>, skip: bool): string {
    if |options| == 0 then ""
    else if options[0].None? || skip then TextUnless(options[1..], skip)
    else
      match options[0]
      case None => ""
      case Some(text) => text
  }

  /** How many of [names] are not empty. The test is a negation, so its first branch is the step. */
  function Filled(names: seq<string>): nat {
    if !(|names| == 0) then (if names[0] == "" then 0 else 1) + Filled(names[1..]) else 0
  }

  /** How many [names] there are. Only ghost code reads the element or has the name item. */
  function Tally(names: seq<string>, ghost item: string): nat {
    if |names| < 1 then 0 else 1 + Tally(names[1..], names[0])
  }

  /** The last of [names], or [last]. A variable that only the proof reads has the name item. */
  function Latest(names: seq<string>, last: string): string {
    if 0 < |names| then
      var item, next := |names|, names[0];
      assert item > 0;
      Latest(names[1..], next)
    else last
  }

  // From here on every loop keeps the while form.

  /** The test is not an emptiness test. */
  function Pairings(names: seq<string>): nat {
    if |names| < 2 then 0 else 1 + Pairings(names[1..])
  }

  /** The empty branch mentions [names]. */
  function Emptied(names: seq<string>): seq<string> {
    if |names| == 0 then names else Emptied(names[1..])
  }

  /** A step reads the length of [names]. */
  function Lengths(names: seq<string>): nat {
    if |names| == 0 then 0 else |names| + Lengths(names[1..])
  }

  /** One call passes [names] on as it is. */
  function Repeated(names: seq<string>, times: Small): nat
    decreases |names|, times
  {
    if |names| == 0 then 0
    else if times == 0 then Repeated(names[1..], 3)
    else 1 + Repeated(names, times - 1)
  }

  /** A let variable has the name of the loop variable. */
  predicate HasLet(names: seq<string>, wanted: string) {
    if |names| == 0 then false
    else
      var item := names[0];
      if item == wanted then true else HasLet(names[1..], wanted)
  }

  /** A quantifier variable has that name, beside a read of the element. */
  predicate HasAny(names: seq<string>, wanted: seq<string>) {
    if |names| == 0 then false
    else if (exists item <- wanted :: item == names[0]) then true
    else HasAny(names[1..], wanted)
  }

  /** A comprehension variable has that name. */
  function Common(groups: seq<set<string>>, kept: set<string>): set<string> {
    if |groups| == 0 then kept
    else Common(groups[1..], set item <- kept | item in groups[0])
  }

  /** A parameter has that name, and no step reads its element. */
  function Fallback(names: seq<string>, item: string): string {
    if |names| == 0 then item else Fallback(names[1..], item)
  }

  /** A pattern variable has that name, although nothing reads it. */
  function Held(options: seq<Option<string>>): nat {
    if |options| == 0 then 0
    else
      match options[0]
      case None => Held(options[1..])
      case Some(item) => 1 + Held(options[1..])
  }

  /** A type parameter has that name. */
  function LastOr<item>(values: seq<item>, last: item): item {
    if |values| == 0 then last else LastOr(values[1..], values[0])
  }

  /** A variable inside a nested pattern has that name. */
  function Inner(options: seq<Option<Option<string>>>): string {
    if |options| == 0 then ""
    else
      match options[0]
      case Some(Some(item)) => item + Inner(options[1..])
      case _ => Inner(options[1..])
  }

  /** The empty branch goes on with another sequence, once if [again]. */
  function Restarted(names: seq<string>, again: bool, found: string): string
    decreases again, |names|
  {
    if |names| == 0 then (if again then Restarted(["x", "y"], false, found) else found)
    else Restarted(names[1..], again, found + names[0])
  }

  /** What is left of [names] is the new value of a second parameter too. */
  function LastRest(names: seq<string>, rest: seq<string>): seq<string> {
    if |names| == 0 then rest else LastRest(names[1..], names[1..])
  }

  /** After the test Dart would know the constructor of a variable, and not that of an element. */
  function HeadText(options: seq<Option<string>>): string {
    if |options| == 0 then ""
    else if options[0].Some? then
      (match options[0]
       case None => ""
       case Some(text) => text)
    else HeadText(options[1..])
  }

  /** Dart would know it after a test inside a conditional as well. */
  function TextIf(options: seq<Option<string>>, wanted: bool): string {
    if |options| == 0 then ""
    else if (if options[0].Some? then wanted else false) then
      (match options[0]
       case None => ""
       case Some(text) => text)
    else TextIf(options[1..], wanted)
  }

  /** Dart would know it after a variable that holds the test as well. */
  function TextWhen(options: seq<Option<string>>): string {
    if |options| == 0 then ""
    else
      var present := options[0].Some?;
      if present then
        (match options[0]
         case None => ""
         case Some(text) => text)
      else TextWhen(options[1..])
  }

  /** On the right of && Dart would know what the left side found. */
  predicate HasText(options: seq<Option<string>>, wanted: string) {
    if |options| == 0 then false
    else if options[0].Some? && (match options[0] case None => false case Some(text) => text == wanted) then true
    else HasText(options[1..], wanted)
  }

  /** On the right of || it would know that the left side does not hold. */
  predicate AllBlank(options: seq<Option<string>>) {
    if |options| == 0 then true
    else if !options[0].Some? || (match options[0] case None => false case Some(text) => text == "") then
      AllBlank(options[1..])
    else false
  }

  /** On the right of ==> it would know that the two sides of the equality have different constructors. */
  predicate AllMissing(options: seq<Option<string>>) {
    if |options| == 0 then true
    else if options[0].Some? ==> options[0] == None then AllMissing(options[1..])
    else false
  }

  /** It would know that a second test for the same constructor always holds. */
  predicate HasSome(options: seq<Option<string>>, flag: bool) {
    if |options| == 0 then false
    else if options[0].Some? && (flag || options[0].Some?) then true
    else HasSome(options[1..], flag)
  }

  /** In a comprehension it would know a condition in the ones after it. */
  function Filtered(options: seq<Option<string>>, names: set<string>, flag: bool): set<string> {
    if |options| == 0 then names
    else Filtered(options[1..], (set name <- names | options[0].Some? && (flag || options[0].Some?)), flag)
  }

  /** It would know it in the term as well. */
  function Swapped(options: seq<Option<string>>, names: set<string>): set<string> {
    if |options| == 0 then names
    else
      Swapped(options[1..], set name <- names | options[0].Some? ::
        (match options[0] case None => name case Some(text) => text))
  }

  /** Inside a case of a match on the element it would know the constructor. */
  function SecondLook(options: seq<Option<string>>): string {
    if |options| == 0 then ""
    else
      match options[0]
      case None => SecondLook(options[1..])
      case Some(_) => (match options[0] case None => "" case Some(text) => text)
  }
}

// Dart learns the constructor of a hidden field of a variable, and never that of a public field.
module Hidden {
  export
    reveals Lamp, Desk
    provides Panel, Build, LevelOnDesks, LevelsOf, LevelAfterTest, LevelInside, LevelInCase

  datatype Lamp = Off | On(level: string)

  /** Dart callers can look into a desk. */
  datatype Desk = Desk(lamp: Lamp)

  /** Dart callers cannot look into a panel. */
  datatype Panel = Panel(lamp: Lamp)

  function Build(lamp: Lamp): Panel { Panel(lamp) }

  /** A test on a public field teaches Dart nothing, so this is a for-in loop. */
  function LevelOnDesks(desks: seq<Desk>): string {
    if |desks| == 0 then ""
    else if desks[0].lamp.On? then (match desks[0].lamp case Off => "" case On(level) => level)
    else LevelOnDesks(desks[1..])
  }

  /** One match on the hidden field, so this is a for-in loop too. */
  function LevelsOf(panels: seq<Panel>): seq<string> {
    if |panels| == 0 then []
    else
      match panels[0].lamp
      case Off => LevelsOf(panels[1..])
      case On(level) => [level] + LevelsOf(panels[1..])
  }

  /** After the test Dart would know the constructor of the hidden field. The while form stays. */
  function LevelAfterTest(panels: seq<Panel>): string {
    if |panels| == 0 then ""
    else if panels[0].lamp.On? then (match panels[0].lamp case Off => "" case On(level) => level)
    else LevelAfterTest(panels[1..])
  }

  /** It would know it in a match on the element as well. */
  function LevelInside(panels: seq<Panel>): string {
    if |panels| == 0 then ""
    else if panels[0].lamp.On? then (match panels[0] case Panel(Off) => "" case Panel(On(level)) => level)
    else LevelInside(panels[1..])
  }

  /** And after a pattern that looks into the element. */
  function LevelInCase(panels: seq<Panel>): string {
    if |panels| == 0 then ""
    else
      match panels[0]
      case Panel(On(_)) => (match panels[0].lamp case Off => "" case On(level) => level)
      case Panel(_) => LevelInCase(panels[1..])
  }
}

// A private function may have a precondition, which makes these steps total. They keep the while form.
module Pairs {
  export provides EveryOther, HasDouble, Start

  /** Whether two neighbours in [names] are the same. */
  predicate HasDouble(names: seq<string>) { DoubleIn(names, |names|) }

  /** A step reads the second element. */
  predicate DoubleIn(names: seq<string>, count: nat)
    requires count == |names|
  {
    if |names| == 0 then false
    else if count > 1 && names[0] == names[1] then true
    else DoubleIn(names[1..], count - 1)
  }

  /** The first [count] of [names] in one string, or nothing when there are not so many. */
  function Start(names: seq<string>, count: int): string {
    if 0 < count <= |names| then StartOf(names, count) else ""
  }

  /** A call passes on only a part of what is left. */
  function StartOf(names: seq<string>, count: int): string
    requires |names| == 0 || 0 < count <= |names|
    decreases |names|
  {
    if |names| == 0 then "" else names[0] + StartOf(names[1..count], count - 1)
  }

  function EveryOther(names: seq<string>): seq<string> {
    if |names| % 2 == 0 then Firsts(names) else []
  }

  /** A call passes on what is left after two elements. */
  function Firsts(names: seq<string>): seq<string>
    requires |names| % 2 == 0
  {
    if |names| == 0 then [] else [names[0]] + Firsts(names[2..])
  }
}
