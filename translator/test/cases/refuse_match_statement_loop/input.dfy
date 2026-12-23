// A match with a tail call in a case becomes a switch statement in the loop. Dart does not see that
// the cases below cover every pair with a string in it.
module Loops {
  function Last(names: seq<string>, row: (bool, string)): string {
    if |names| == 0 then row.1
    else
      match row
      case (true, name) => name
      case (false, _) => Last(names[1..], row)
  }
}
