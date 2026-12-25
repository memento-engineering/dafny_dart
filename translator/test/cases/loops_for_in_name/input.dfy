// The library has a declaration with the Dart name of the loop variable, `item`. The variable would
// hide it, so the walk keeps the while form.
module Marks {
  function Item(name: string): string {
    name + "!"
  }

  function Marked(names: seq<string>): string {
    if |names| == 0 then "" else Item(names[0]) + Marked(names[1..])
  }
}
