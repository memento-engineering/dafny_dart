// The forms of an import. None leaves a trace in the Dart.
module Colors {
  type Name = string

  datatype Color = Red | Green
}

module Palette {
  import opened Colors
  import C = Colors

  predicate Same(left: C.Color, right: Color) {
    left == right && left == C.Red
  }

  function NameOf(color: C.Color): Name {
    match color
    case Red => "red"
    case Green => "green"
  }
}
