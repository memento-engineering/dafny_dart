// Strings are Dart strings: literals, equality and concatenation. This file has no module, so its
// declarations are in Dafny's default module.

function Greeting(): string {
  "hello"
}

function Nothing(): string {
  ""
}

function Quotes(): string {
  "it's \"quoted\""
}

function Dollar(): string {
  "cost: $5 ${total}"
}

function Controls(): string {
  "tab\there\nline\r\0end"
}

function Backslash(): string {
  "C:\\temp"
}

function Escaped(): string {
  "caf\U{E9} \U{1F600}"
}

function Written(): string {
  "naïve ☃"
}

function Verbatim(): string {
  @"a ""quoted"" \n"
}

predicate IsAccepted(status: string) {
  status == "accepted"
}

predicate Differ(a: string, b: string) {
  a != b
}

function Join(a: string, b: string): string {
  a + "/" + b
}

function Kind(status: string): string {
  match status
  case "accepted" => "binding"
  case "it's" => "quoted"
  case _ => "unknown"
}

predicate Listed(status: string, known: seq<string>) {
  status in known
}
