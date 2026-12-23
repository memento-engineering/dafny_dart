// A datatype whose constructors all take no arguments becomes a Dart enum.
module Lights {
  /** The colours of a traffic light. */
  datatype Light = Red | Amber | Green

  /** What a driver does at a light. */
  datatype Action = Stop | Default | Continue

  /** The colour that follows [light]. */
  function Next(light: Light): Light {
    match light
    case Red => Green
    case Amber => Red
    case Green => Amber
  }

  /** What to do at [light]. */
  function ActionAt(light: Light): Action {
    match light
    case Green => Continue
    case _ => Stop
  }

  predicate MayGo(light: Light) {
    light == Green
  }

  predicate MustWait(light: Light) {
    light != Green
  }

  predicate IsRed(light: Light) {
    light.Red?
  }

  function Fallback(): Action {
    Default
  }
}
