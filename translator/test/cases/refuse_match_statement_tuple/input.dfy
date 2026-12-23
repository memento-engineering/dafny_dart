// A record with a string in it is not a type whose switch statements Dart checks.
module Pairs {
  function Label(name: string, open: bool): string {
    match (name, open)
    case (text, true) =>
      var shown := text + "!";
      shown + shown
    case (text, false) => text
  }
}
