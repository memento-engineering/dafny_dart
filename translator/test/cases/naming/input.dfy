// How Dafny names become Dart names.
module Naming {
  datatype Mode = Default | Final | Other

  function URLOf(host: string): string {
    "https://" + host
  }

  function ID(text: string): string {
    text
  }

  function IsHTTPS(url: string): bool {
    url == URLOf("localhost")
  }

  function X(): Mode {
    Final
  }

  function Switch(mode: Mode): Mode {
    match mode
    case Default => Other
    case _ => Default
  }

  function With(final: string, late: bool): string {
    if late then final else ""
  }

  function Rows(row: string): seq<string> {
    [row]
  }

  function FirstRow(rows: seq<seq<string>>): seq<string> {
    if |rows| == 0 then Rows("") else rows[0]
  }

  function Longer(text: string): string {
    var text' := text + text;
    var text'' := text' + text';
    text''
  }
}
