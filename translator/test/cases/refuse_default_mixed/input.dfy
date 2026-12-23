// A positional parameter with a default value next to a nameonly parameter, after it or before it.
// Dart cannot have optional positional parameters and named parameters together.
module Calls {
  function Join(first: string, second: string := "x", nameonly upper: bool): string {
    if upper then first else first + second
  }

  function Tag(nameonly first: string, second: string := "y"): string {
    first + second
  }
}
