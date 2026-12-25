// Without --code-points a Dafny type and constructor named ValueString keep the name, although the
// library imports the package that has a ValueString too: a string is a Dart String here.
module Names {
  datatype ValueString = ValueString(text: string, pinned: bool)

  function Pin(item: ValueString): ValueString {
    ValueString(item.text, true)
  }

  function TextOf(item: ValueString): string {
    match item
    case ValueString(text, _) => text
  }

  function Append(items: seq<ValueString>, last: ValueString): seq<ValueString> {
    items + [last]
  }
}
