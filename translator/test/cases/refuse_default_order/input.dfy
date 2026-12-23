// A positional parameter without a default value follows one that has a default. In Dart only the
// last positional parameters can be optional.
module Calls {
  function Join(first: string := "x", second: string): string {
    first + second
  }
}
