// With --code-points a constructor call with a string in it is no Dart constant, so it is no default value.
module Texts {
  datatype Style = Style(mark: string)

  datatype Line = Line(text: string, style: Style := Style("-"))
}
