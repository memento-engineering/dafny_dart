// Datatypes are compared by content, and a function has only identity.
module Rules {
  datatype Rule = Rule(name: string, test: int -> bool) // refused
}
