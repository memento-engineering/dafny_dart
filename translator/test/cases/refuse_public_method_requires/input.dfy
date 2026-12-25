// A method that Dart can call must be total, like a function of the module.
module Heads {
  datatype Names = Names(items: seq<string>) {
    function First(): string
      requires |items| > 0
    {
      items[0]
    }
  }
}
