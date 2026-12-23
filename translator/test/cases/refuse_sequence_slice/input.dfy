// A slice without bounds is the sequence itself.
module Slices {
  function Copy(names: seq<string>): seq<string> {
    names[..]
  }
}
