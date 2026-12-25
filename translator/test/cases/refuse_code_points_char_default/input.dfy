// A character literal is not on the list of default values, with --code-points too. The function is private,
// because a public one could not take a char at all.
module Cells {
  export

  datatype Cell = Cell(name: string, mark: char := '-') // refused

  function Padded(text: string, mark: char := ' '): string { // refused
    text + [mark]
  }
}
