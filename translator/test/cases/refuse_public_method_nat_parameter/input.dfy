// A Dart caller could pass a negative BigInt where a public method says nat.
module Padding {
  datatype Box = Box(size: int) {
    function Padded(width: nat): Box { Box(size + width) }
  }
}
