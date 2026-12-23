// Where an enum value and an empty collection are written short, as .red and .empty(), and where
// they are written in full.
module Shorthands {
  newtype Steps = s: int | 0 <= s <= 1000

  datatype Light = Red | Amber | Green

  type Signal = Light

  datatype Option<T> = None | Some(value: T)

  datatype Lamp = Lamp(name: string, light: Light, tags: seq<string>)

  // Short: the value a function returns, through if and match.
  function Start(): Light {
    Red
  }

  function Pick(first: bool): Signal {
    if first then Red else Green
  }

  function After(light: Light): Light {
    match light
    case Red => Green
    case Amber => Red
    case Green => Amber
  }

  function NoTags(): seq<string> {
    []
  }

  function NoLamps(): map<string, Lamp> {
    map[]
  }

  function Warm(light: Light): set<Light> {
    if light == Green then {} else {light}
  }

  // Short: the value of a variable.
  function Twice(light: Light): seq<Light> {
    var first := Red;
    var none: seq<Light> := [];
    none + [first, light]
  }

  // Short: an argument of a function or constructor of this library.
  function Dark(name: string): Lamp {
    Lamp(name, Red, [])
  }

  function AfterRed(): Light {
    After(Red)
  }

  // Short: the right side of == and !=.
  predicate IsRed(light: Light) {
    light == Red
  }

  predicate IsLit(lamp: Lamp) {
    lamp.light != Red
  }

  predicate IsUntagged(lamp: Lamp) {
    lamp.tags == []
  }

  predicate AnyRed(lights: seq<Light>) {
    exists light <- lights :: light == Red
  }

  // Short: a pattern.
  predicate BothRed(a: Light, b: Light) {
    match (a, b)
    case (Red, Red) => true
    case _ => false
  }

  predicate IsRedLamp(lamp: Lamp) {
    match lamp
    case Lamp(_, Red, _) => true
    case _ => false
  }

  // In full: the left side of == and !=.
  predicate RedIs(light: Light) {
    Red == light
  }

  // In full: a place whose type is a type parameter.
  function GetOr<T>(option: Option<T>, fallback: T): T {
    match option
    case None => fallback
    case Some(value) => value
  }

  function OrRed(option: Option<Light>): Light {
    GetOr(option, Red)
  }

  function SomeRed(): Option<Light> {
    Some(Red)
  }

  predicate HoldsRed(option: Option<Light>) {
    match option
    case Some(Red) => true
    case _ => false
  }

  // In full: an element, a map entry, a tuple component, an operand, an argument of a method of the
  // runtime package.
  function Both(): seq<Light> {
    [Red, Green]
  }

  function Keyed(light: Light): map<Light, Light> {
    map[Red := light]
  }

  function Pair(): (Light, seq<string>) {
    (Red, [])
  }

  function Joined(tags: seq<string>): seq<string> {
    tags + []
  }

  predicate HasRed(lights: seq<Light>) {
    Red in lights
  }

  // In full: the new values of a tail call.
  function Settle(light: Light, tags: seq<string>, steps: Steps): Light
    decreases steps
  {
    if steps == 0 then light else Settle(Red, [], steps - 1)
  }
}
