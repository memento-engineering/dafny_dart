// The `==` of a generated class has a parameter `other`, which would hide the type.
module Names {
  datatype other = Mk(x: bool)
}

module Constructors {
  datatype Shape = other(x: int) | Two
}

module TypeParameters {
  datatype Box<other> = Box(item: other)
}
