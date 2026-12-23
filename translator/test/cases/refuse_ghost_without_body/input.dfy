// A ghost function without a body is an assumption that there is such a function.
module Checks {
  ghost function Rank(name: string): int

  function First(name: string): string
    ensures Rank(name) == Rank(name)
  {
    name
  }
}
