// Dart checks a switch statement for exhaustiveness on some types only, and a class with one constructor is not one.
module Rows {
  datatype Row = Row(name: string, open: bool)

  function Label(row: Row): string {
    match row
    case Row(name, true) =>
      var shown := name + "!";
      shown + shown
    case Row(name, false) => name
  }
}
