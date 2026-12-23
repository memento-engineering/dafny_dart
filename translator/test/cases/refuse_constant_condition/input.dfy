// A datatype with one constructor always has that constructor, so the else branch would be dead code.
module Constant {
  datatype Row = Row(size: int)

  function Size(row: Row): int {
    if row.Row? then row.size else 0
  }
}
