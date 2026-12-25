// The type of a function value is positional, so it cannot name a parameter.
module Named {
  export provides Scaled

  function Scale(x: int, nameonly factor: int): int { x * factor }

  function Apply(f: (int, int) -> int, x: int): int { f(x, 3) }

  function Scaled(x: int): int { Apply(Scale, x) } // refused
}
