// Named arguments go back to the order of the parameters, and ghost ones disappear.
module Arguments {
  datatype Link = Link(from: string, ghost line: int, to: string)

  function Join(first: string, ghost line: int, second: string): string {
    first + "/" + second
  }

  function Subtract(a: int, b: int): int {
    a - b
  }

  function Swapped(): string
    ensures Swapped() == "x/y"
  {
    Join(second := "y", first := "x", line := 3)
  }

  function Three(): int
    ensures Three() == 3
  {
    Subtract(b := 2, a := 5)
  }

  function Made(): Link
    ensures Made().from == "x" && Made().to == "y"
  {
    Link(to := "y", line := 1, from := "x")
  }

  // Positional first, then named.
  function Mixed(): string
    ensures Mixed() == "x/y"
  {
    Join("x", second := "y", line := 0)
  }
}
