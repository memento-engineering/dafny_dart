// A revealed datatype without arguments is a Dart enum, which keeps its values apart from those of
// another. One that is only provided is a sealed class, so two of them cannot share a constructor.
module Signals {
  export provides Light, Flag

  datatype Light = Red | Green

  datatype Flag = White | Red
}

module Paints {
  datatype Wall = Red | Blue

  datatype Door = Red | Brown
}
