// A constructor pattern on a ghost field tests it as much as a literal does, in an enum shape too.
module Origins {
  datatype Origin = Typed | Read

  datatype Mark = Set(ghost origin: Origin) | Clear

  function Show(mark: Mark): string {
    match mark
    case Set(Typed) => "typed"
    case Set(_) => "read"
    case Clear => ""
  }
}
