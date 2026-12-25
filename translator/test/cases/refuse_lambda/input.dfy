// A public function takes no function: a closure written in Dart is not verified.
module Closures {
  type Step = int -> int

  function Apply(f: int -> int, n: int): int { n } // refused

  function Many(fs: seq<int -> int>, n: int): int { n } // refused

  function Named(f: Step, n: int): int { n } // refused
}
