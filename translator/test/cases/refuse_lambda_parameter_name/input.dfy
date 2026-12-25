// The parameters of a lambda follow the rules for variables.
module Names {
  export provides Shadowed, Nested, Collides, Total

  function Shadowed(n: int): int { ((n: int) => n + 1)(n) } // refused

  function Nested(k: int): int { ((m: int) => ((m: int) => m)(m))(k) } // refused

  function Collides(total_: int): int { ((total: int) => total)(total_) } // refused

  function Total(): int { 0 }
}
