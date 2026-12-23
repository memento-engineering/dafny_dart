// The range of a compiled newtype must fit in 53 bits: the upper bound here is 2^53.
module Wides {
  newtype Wide = n: int | 0 <= n <= 0x20_0000_0000_0000
}
