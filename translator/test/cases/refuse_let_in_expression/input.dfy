// A let is compiled where it can become a statement: at the start of a function body, of an
// if branch or of a match case. Here it is an operand.
module Nested {
  function Twice(names: seq<string>): seq<string> {
    names + (var copy := names; copy)
  }
}
