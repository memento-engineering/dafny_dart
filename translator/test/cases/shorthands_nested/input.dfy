// Shorthands below the top of a place. Dart does not hand the type of the left side of == through a
// conditional or a match, so the values there are written in full, and so is everything inside the
// new values of a tail call.
module Nested {
  newtype Steps = s: int | 0 <= s <= 1000

  datatype Light = Red | Amber | Green

  datatype Option<T> = None | Some(value: T)

  datatype Lamp = Lamp(light: Light, tags: seq<string>)

  // In full: a branch of a conditional or a match on the right side of ==.
  predicate Matches(light: Light, stop: bool) {
    light == (if stop then Red else Green)
  }

  predicate Differs(tags: seq<string>, stop: bool) {
    tags != match stop case true => [] case false => ["go"]
  }

  // Short: an argument in a branch, also there.
  predicate IsDark(lamp: Lamp, stop: bool) {
    lamp == (if stop then Lamp(Red, []) else Lamp(Green, ["go"]))
  }

  // Short: a component of a tuple pattern, below a field that is declared with a type parameter.
  predicate HoldsRed(option: Option<(Light, bool)>) {
    match option
    case Some((Red, _)) => true
    case _ => false
  }

  // Short: a branch of a match in a branch of an if, as an argument.
  function Choose(stop: bool, light: Light): Lamp {
    Lamp(if stop then Red else match light case Red => Amber case _ => Green, [])
  }

  // In full: everything in the new values of a tail call.
  function Settle(lamp: Lamp, lit: bool, steps: Steps): Lamp
    decreases steps
  {
    if steps == 0 then lamp
    else if lit then Settle(Lamp(Red, []), lamp.light == Red, steps - 1)
    else Settle(Lamp(match lamp.light case Red => Green case _ => Red, lamp.tags), true, steps - 1)
  }
}
