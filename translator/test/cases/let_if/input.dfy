// if and let. A body that needs statements becomes a block of finals and early returns; any other
// body is one expression.
module Lets {
  datatype Option<T> = None | Some(value: T)

  function Pick(first: string, second: string, wantFirst: bool): string {
    if wantFirst then first else second
  }

  function Grade(passed: bool, tardy: bool): string {
    if !passed then "fail" else if tardy then "late pass" else "pass"
  }

  function Describe(names: seq<string>): string {
    if |names| == 0 then "nobody"
    else
      var first := names[0];
      var rest := names[1..];
      if |rest| == 0 then first else first + " and others"
  }

  function Framed(text: string): seq<string> {
    var edge, side := "+--+", "|";
    [edge, side + text + side, edge]
  }

  function Doubled(names: seq<string>, extra: string): seq<string> {
    var names' := names + [extra];
    names' + names'
  }

  function Summary(option: Option<seq<string>>): string {
    match option
    case None => "none"
    case Some(names) =>
      var head := if |names| == 0 then "" else names[0];
      head + "!"
  }

  function Wrap(option: Option<string>, fallback: Option<string>): seq<string> {
    [if option.Some? then "some" else "none", match fallback case None => "" case Some(text) => text]
  }
}
