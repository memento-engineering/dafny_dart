// A newtype is compiled only when its constraint is a range between two integer literals.
module Evens {
  newtype Even = n: int | n % 2 == 0
}
