// With --code-points every string of the library is a ValueString: in signatures, fields, type arguments
// and synonyms, as a literal and as the start of an accumulator. A Dafny type named ValueString gets a _.
// The first functions are those of the case strings, and Kind compares with if and not with match.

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

predicate Listed(status: string, known: seq<string>) {
  status in known
}

/** [names] as a path, each followed by a slash, and then a dot. */
function Path(names: seq<string>): string {
  if |names| == 0 then "." else names[0] + "/" + Path(names[1..])
}

/** [names] joined from the last to the first. */
function Backwards(names: seq<string>): string {
  if |names| == 0 then "" else Backwards(names[1..]) + names[0]
}

function Kind(status: string): string {
  if status == "accepted" then "binding"
  else if status == "it's" then "quoted"
  else "unknown"
}

type Slug = string

datatype Note = Note(title: string, tags: seq<string>)

datatype ValueString = ValueString(text: string, pinned: bool)

function Pin(item: ValueString): ValueString {
  ValueString(item.text, true)
}

function TextOf(item: ValueString): string {
  match item
  case ValueString(text, _) => text
}

function SlugOf(note: Note): Slug { note.title }

function Cleared(): string { [] }

predicate IsEmpty(text: string) { text == "" }

function Same(text: string): string { text + "" }

function Titled(title: string): Note { Note(title, [title, ""]) }

function Blank(): Note { Note("", []) }

function Entitled(titles: map<string, Note>, title: string): string {
  if title in titles then titles[title].title else ""
}

function Relabelled(): map<string, string> {
  map["a" := "first", "a" := "last"]
}

// The last of the names, where an empty one counts, or else what was found before.
function Last(names: seq<string>, found: string): string {
  if |names| == 0 then found
  else if names[0] == "" then Last(names[1..], "")
  else Last(names[1..], names[0])
}
