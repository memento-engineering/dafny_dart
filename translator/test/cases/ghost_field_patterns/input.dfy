// A case may name a ghost field but not test it: the field is not there when the program runs.
module Origins {
  datatype Origin = Typed | Read(line: int)

  datatype Tagged = Tagged(name: string, ghost origin: Origin, live: bool)

  datatype Mark = Set(ghost line: int) | Clear

  function Show(tagged: Tagged): string {
    match tagged
    case Tagged(name, _, true) => name
    case Tagged(name, origin, false) =>
      assert origin == tagged.origin;
      "(" + name + ")"
  }

  predicate IsSet(mark: Mark) {
    match mark
    case Set(_) => true
    case Clear => false
  }
}
