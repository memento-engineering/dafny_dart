// What to write where Dart would know the constructor too early, and what it keeps apart itself.
module Matches {
  datatype Option<T> = None | Some(value: T)
  datatype Row = Row(name: string, open: bool)

  /** The remedy: a new variable has the type of the datatype. */
  function Show(option: Option<bool>): string {
    if !option.Some? then "none"
    else
      var again := option;
      match again
      case None => "none"
      case Some(true) =>
        var yes := "yes";
        yes + yes
      case Some(false) => "no"
  }

  function Built(number: int): int {
    var built := Some(number);
    match built case None => 0 case Some(value) => value + 1
  }

  /** The last case covers all that is left, so Dart sees the end of the switch. */
  function Label(row: Row): string {
    match row
    case Row(name, true) =>
      var shown := name + "!";
      shown + shown
    case Row(name, _) => name
  }

  function LabelPair(name: string, open: bool): string {
    match (name, open)
    case (text, true) =>
      var shown := text + "!";
      shown + shown
    case (text, _) => text
  }

  /** Dart checks a record of bools and sealed classes by itself. */
  function Both(option: Option<int>, flag: bool): int {
    match (option, flag)
    case (Some(value), true) =>
      var twice := value + value;
      twice + 1
    case (Some(value), false) => value
    case (None, _) => 0
  }

  /** A test that failed says nothing, and neither does one of two. */
  function Either(option: Option<int>, flag: bool): int {
    if option.Some? && flag then 1
    else if option.None? || option.Some? then
      match option case None => 2 case Some(value) => value
    else 3
  }

  /** The variable of the comprehension is not used. */
  function Any(rows: seq<Row>): set<bool> {
    set row <- rows :: row.Row?
  }

  function Dropped(row: Row): bool {
    var same := row;
    same.Row?
  }
}
