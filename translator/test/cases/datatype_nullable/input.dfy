// A datatype marked {:dart_nullable} converts from and to a nullable Dart value. The type itself stays a
// sealed class.
module Options {
  datatype {:dart_nullable} Option<T> = None | Some(value: T) {
    function GetOr(fallback: T): T {
      match this
      case None => fallback
      case Some(value) => value
    }
  }

  // Without type parameters, in the other order, with a named field and a ghost one.
  datatype {:dart_nullable} Legacy = Known(nameonly id: string) | Unknown(ghost reason: string)

  function Nested(known: bool): Option<Option<string>> {
    if known then Some(None) else None
  }
}

// Without the attribute both names are free.
module Unmarked {
  datatype Plain = Plain(orNull: string) {
    function FromNullable(): string { orNull }
  }
}

// A private function has an underscore in front of its Dart name, so it meets neither member.
module Hidden {
  export
    reveals Choice
    provides Choice.Text, Chosen

  datatype {:dart_nullable} Choice = Nothing | Picked(name: string) {
    function OrNull(): string {
      match this
      case Nothing => ""
      case Picked(name) => name
    }

    function Text(): string { OrNull() }
  }

  function FromNullable(name: string): Choice { Picked(name) }

  function Chosen(name: string): Choice { FromNullable(name) }
}
