// A match whose cases need statements becomes a switch statement, at any depth, and the innermost
// one that needs none is returned as a switch expression.
module Statements {
  datatype Option<T> = None | Some(value: T)

  datatype Result<T> = Ok(value: T) | Err(error: string)

  datatype Mode = Strict | Lenient

  datatype Item = Item(name: string, alias: Option<string>, mode: Mode)

  function Parse(text: string): Result<string> {
    if text == "" then Err("empty") else Ok(text)
  }

  // A switch statement inside a switch statement, and a switch expression inside that.
  function Resolve(first: string, second: string, alias: Option<string>): Result<string> {
    match Parse(first)
    case Err(error) => Err(error)
    case Ok(left) =>
      match Parse(second)
      case Err(error) => Err("second: " + error)
      case Ok(right) =>
        var joined := left + "/" + right;
        match alias
        case None => Ok(joined)
        case Some(name) => Ok(joined + "@" + name)
  }

  // An if in a case is a statement as soon as one of its branches is not plain.
  function Admit(text: string, mode: Mode, blocked: set<string>): Result<string> {
    match Parse(text)
    case Err(error) => Err(error)
    case Ok(name) =>
      if name in blocked then Err("blocked")
      else
        match mode
        case Strict => Err("strict")
        case Lenient => Ok(name)
  }

  // After a let, a match that needs no statements is returned as an expression.
  function Aliases(items: seq<Item>, known: map<string, string>): map<string, string> {
    if |items| == 0 then known
    else
      var item := items[0];
      match item.alias
      case None => Aliases(items[1..], known)
      case Some(alias) =>
        if alias in known then known
        else Aliases(items[1..], known[alias := item.name])
  }

  // The statement form over an enum, a bool and a string.
  function Explain(mode: Mode, loud: bool, text: string): string {
    match mode
    case Strict =>
      var prefix := "strict " + text;
      prefix + prefix
    case Lenient =>
      match loud
      case true =>
        var shout := text + "!";
        shout + shout
      case false =>
        match text
        case "" => "nothing"
        case _ =>
          var twice := text + text;
          twice
  }
}
