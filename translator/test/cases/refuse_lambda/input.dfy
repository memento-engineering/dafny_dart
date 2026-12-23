// Lambdas and other function values are outside the compiled subset.
module Lambdas {
  function AddOne(n: int): int {
    ((m: int) => m + 1)(n)
  }
}
