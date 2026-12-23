// Dafny keeps the constructors of each datatype apart. Dart classes share one namespace, so two
// constructors named Square cannot both become classes.
module Shapes {
  datatype Shape = Circle(radius: string) | Square(side: string)

  datatype Tile = Blank(note: string) | Square(colour: string)
}
