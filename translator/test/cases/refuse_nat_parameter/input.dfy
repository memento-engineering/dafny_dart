// A Dart caller could pass a negative BigInt where a public function says nat.
module Padding {
  function Pad(width: nat): seq<string> {
    if width == 0 then [] else [""] + Pad(width - 1)
  }
}
