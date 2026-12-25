// With --code-points an index into a string is still refused, for the type of its result: a char.
module Texts {
  export

  predicate SameStart(a: string, b: string)
    requires a != "" && b != ""
  {
    // One refusal for both: a type is refused once in a function.
    a[0] == b[0]
  }
}
