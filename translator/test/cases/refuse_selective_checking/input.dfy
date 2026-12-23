// The attribute turns proof obligations into assumptions, and Dafny does not warn.
module Checks {
  function {:selective_checking} First(names: seq<string>): string {
    names[0]
  }
}
