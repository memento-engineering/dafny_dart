// The hidden field Circle and the hidden class of the constructor Circle are both _Circle in Dart, and
// the field would hide the class.
module Shapes {
  export provides Shape

  datatype Shape = Circle(name: string) | Square(Circle: string)
}
