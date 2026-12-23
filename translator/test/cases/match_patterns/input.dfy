// The pattern forms of match: constructor, literal, wildcard, binder, alternatives, tuple, nested.
module Patterns {
  newtype Level = n: int | 0 <= n <= 9

  datatype Light = Red | Amber | Green

  datatype Reading = Missing | Measured(level: Level) | Named(name: string, light: Light)

  function OfBool(flag: bool): string {
    match flag
    case true => "yes"
    case false => "no"
  }

  function OfLevel(level: Level): string {
    match level
    case 0 => "off"
    case 9 => "full"
    case _ => "partial"
  }

  function OfText(text: string): Light {
    match text
    case "red" => Red
    case "amber" => Amber
    case _ => Green
  }

  predicate Warns(light: Light) {
    match light
    case Red | Amber => true
    case Green => false
  }

  function Echo(reading: Reading): Reading {
    match reading
    case Missing => Measured(0)
    case other => other
  }

  predicate Agree(a: Light, b: Light) {
    match (a, b)
    case (Red, Red) => true
    case (Amber, Amber) => true
    case (Green, Green) => true
    case _ => false
  }

  function Summary(reading: Reading): string {
    match reading
    case Missing => "missing"
    case Measured(0) => "off"
    case Measured(_) => "on"
    case Named("main", Red) => "main is red"
    case Named(name, Red) => name
    case Named(_, _) => "fine"
  }
}
