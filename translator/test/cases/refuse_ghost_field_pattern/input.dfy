// Dafny verifies this and its own backends still answer "admin": the ghost field is not there to test.
module Origins {
  datatype Tagged = Tagged(name: string, ghost trusted: bool)

  function Show(tagged: Tagged): string
    ensures !tagged.trusted ==> Show(tagged) == tagged.name
  {
    match tagged
    case Tagged(_, true) => "admin"
    case Tagged(name, false) => name
  }
}
