// A function that Dart can call must be total, because Dart callers are not verified.
module Heads {
  function Head(names: seq<string>): string
    requires |names| > 0
  {
    names[0]
  }
}
