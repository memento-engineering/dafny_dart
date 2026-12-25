// A function declared in a datatype becomes a method of its Dart class.
module Methods {
  newtype Steps = s: int | 0 <= s <= 1000

  // Without constructor arguments: methods of an enum.
  datatype Light = Red | Amber | Green {
    /** The light that follows this one. */
    function Next(): Light {
      match this case Red => Green case Amber => Red case Green => Amber
    }

    predicate IsRed() { Red? }

    static function Start(): Light { Red }
  }

  // One constructor: methods of the final class. A name in scope puts `this.` in front of a member.
  datatype Label = Label(name: string, pinned: bool) {
    function Renamed(name: string): Label { if name == "" then this else Label(name, pinned) }

    predicate IsNamed(name: string) { this.name == name }

    function Title(): string { if pinned then "* " + name else name }

    function Line(): string { Title() + ";" }

    function Headed(title: string): string { title + ": " + Title() }

    // In Dart the variable is in scope in its whole block, also in front of its declaration.
    function Tagged(tag: string): string {
      if name == "" then tag
      else
        var name := name + " " + tag;
        name
    }

    predicate AllNamed(names: seq<string>) { forall name <- names :: name == this.name }

    function Others(names: seq<string>): set<string> { set name <- names | name != this.name :: name }

    static function Plain(name: string): Label { Label(name, false) }

    static function Blank(): Label { Plain("") }
  }

  // Several constructors: methods of the sealed class. [GetOr] is written once.
  datatype Result<T> = Ok(value: T) | Err(error: string) {
    /** The value, or [fallback] for an error. */
    function GetOr(fallback: T): T { match this case Ok(value) => value case Err(_) => fallback }

    function Both<U>(other: Result<U>): Result<(T, U)> {
      match this
      case Err(error) => Err(error)
      case Ok(first) =>
        (match other case Err(error) => Err(error) case Ok(second) => Ok((first, second)))
    }

    function Twin(): Result<(T, T)> { Both(this) }

    // Dart never gives `this` a narrower type, so a match after a test is no dead code.
    function Kind(): string {
      if Ok? then (match this case Ok(_) => "ok" case Err(_) => "error") else "error"
    }

    static function Of<U>(value: T, note: U): (Result<T>, U) { (Ok(value), note) }

    static function Last(results: seq<Result<T>>, last: Result<T>): Result<T>
      decreases |results|
    {
      if |results| == 0 then last else Last(results[1..], results[0])
    }

    // Each call has another type argument than the one before.
    static function Nest(item: T, depth: Steps): Steps
      decreases depth
    {
      if depth == 0 then 0 else Result.Nest([item], depth - 1)
    }
  }

  datatype Stack<T> = Empty | Push(top: T, rest: Stack<T>) {
    /** The number of elements. */
    function Length(): int
      decreases this
    {
      match this case Empty => 0 case Push(_, rest) => 1 + rest.Length()
    }
  }

  // A field that every constructor has, and ghost members, which leave no trace.
  datatype Size = Small(amount: int) | Large(amount: int, extra: int) {
    function Twice(): int { amount * 2 }

    // A pattern variable is in scope in its own case: here with the name of a field and of a method.
    function Plus(other: Size): int {
      match other
      case Small(amount) => this.amount - amount
      case Large(amount, twice) => this.amount - amount + Twice() * twice
    }

    // The same in a switch statement, and no longer in the case after it.
    function Beyond(other: Size): int {
      match other
      case Small(amount) =>
        var gap := this.amount - amount;
        if gap < 0 then 0 else gap
      case Large(_, twice) =>
        var gap := amount - twice;
        if gap < 0 then Twice() else gap
    }

    lemma Same() ensures this.amount == amount { }

    ghost predicate Valid() { amount > 0 }
  }

  datatype Scale = Scale(step: int) {
    function Climb(from: int, times: Steps): int
      decreases times
    {
      if times == 0 then from else Climb(from + step, times - 1)
    }
  }

  // The field has the name of the variable that the loop collects in.
  datatype Meter = Meter(acc: int) {
    function Sum(values: seq<int>): int
      decreases |values|
    {
      if |values| == 0 then acc else values[0] + Sum(values[1..])
    }
  }

  // A for-in loop has a variable `item`, which is in scope inside the loop and not after it.
  datatype Tag = Tag(item: string, mark: string) {
    predicate Within(names: seq<string>)
      decreases |names|
    {
      if |names| == 0 then item == ""
      else if names[0] == item then true
      else Within(names[1..])
    }

    // The variable of the last branch is in scope in the loop in front of it too.
    function Closing(names: seq<string>): string
      decreases |names|
    {
      if |names| == 0 then
        var mark := mark + ".";
        mark
      else if names[0] == mark then item
      else Closing(names[1..])
    }
  }

  // The loop variable would hide the type parameter, so the loop keeps the while form.
  datatype Bag<item> = Bag(size: int) {
    predicate Fits(rows: seq<seq<item>>)
      decreases |rows|
    {
      if |rows| == 0 then true
      else if |rows[0]| > size then false
      else Fits(rows[1..])
    }
  }

  // A static function has no receiver, so the nat in the field does not matter.
  datatype Tally = Tally(count: nat) {
    static function Zero(): Tally { Tally(0) }
  }

  // No function inside, so its field may have the name of a function of the module.
  datatype Reading = Reading(total: int)

  function Total(reading: Reading): int { reading.total }

  // Only one constructor of Size has a field `extra`, so the class with the methods has none.
  function Extra(size: Size): int { size.Twice() }

  function AfterRed(): Light { Red.Next().Next() }

  function StartOf(light: Light): Light { light.Start() }

  function Paired(text: string, number: int): (Result<string>, int) { Result.Of(text, number) }

  /** The value of [result], from [GetOr]. */
  function ValueOr(result: Result<string>): string { result.GetOr("none") }
}

// The export set names each function of a datatype by itself, also where it hides the datatype.
module Depot {
  export
    reveals Order, Shelf
    provides Order.Due, Order.Shares, Shelf.LeftOf, Stock, Stock.Of, Stock.Count, Stock.Holds, Stock.With, Stock.Merged, Phase, Phase.First, Phase.Toggled, Phase.IsIdle

  datatype Order = Order(amount: int, fee: int) {
    function Due(): int { Parts()["amount"] + Parts()["fee"] }

    function Parts(): map<string, int> { map["amount" := amount, "fee" := fee] }

    function Shares(count: int): int { if count <= 0 then 0 else Share(count) + Repeated(3) }

    // Dart cannot call these two, so they need not be total.
    function Share(count: int): int
      requires count != 0
    {
      amount / count
    }

    function Repeated(times: nat): int { fee * times }
  }

  // Nor does the nat in the field matter for a method that Dart cannot call.
  datatype Shelf = Shelf(count: nat) {
    static function LeftOf(count: int): int { if count < 0 then 0 else Shelf(count).Left() }

    function Left(): int { count + 1 }
  }

  datatype Stock = Stock(names: seq<string>) {
    static function Of(names: seq<string>): Stock { Stock(names) }

    function Count(): int { |names| }

    predicate Holds(name: string) { name in names }

    function With(names: seq<string>): Stock { Stock(this.names + names) }

    function Merged(other: Stock): Stock { With(other.names) }
  }

  datatype Phase = Idle | Busy {
    static function First(): Phase { Idle }

    function Toggled(): Phase { match this case Idle => Busy case Busy => Idle }

    predicate IsIdle() { Idle? }
  }
}
