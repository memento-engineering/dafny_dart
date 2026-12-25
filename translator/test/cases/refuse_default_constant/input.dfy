// Default values that are not Dart constants: a BigInt, a collection with an element, another
// parameter, a function call, and a constructor with a type parameter of the function. The
// collection is a sequence, a set and a map.
module Calls {
  datatype Option<T> = None | Some(value: T)

  function Zero(): string {
    ""
  }

  function Add(a: int, b: int := 1): int {
    a + b
  }

  function Names(first: string, rest: seq<string> := ["x"]): seq<string> {
    [first] + rest
  }

  function Twice(first: string, second: string := first): string {
    first + second
  }

  function Called(first: string, second: string := Zero()): string {
    first + second
  }

  function GetOr<T>(fallback: T, option: Option<T> := None): T {
    match option
    case None => fallback
    case Some(value) => value
  }

  function Tags(first: string, rest: set<string> := {"x"}): set<string> {
    {first} + rest
  }

  function Notes(first: string, rest: map<string, string> := map["x" := "y"]): map<string, string> {
    rest[first := ""]
  }
}
