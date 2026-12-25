// What stays accepted where Dart knows the constructor of a field. A test tells it something about a
// hidden field and nothing about a public one, or about a component of a tuple.
module Held {
  export
    reveals Lamp
    provides Panel, Build, Again, AgainInside, OnlyName

  datatype Lamp = Off | On(level: string)

  datatype Panel = Panel(lamp: Lamp, name: string)

  function Build(lamp: Lamp, name: string): Panel { Panel(lamp, name) }

  /** The remedy: a new variable for the hidden field. */
  function Again(panel: Panel): string {
    if panel.lamp.On? then
      var lamp := panel.lamp;
      match lamp case Off => "off" case On(level) => level
    else "none"
  }

  function AgainInside(panel: Panel): string {
    match panel.lamp
    case Off => "off"
    case On(_) =>
      var lamp := panel.lamp;
      match lamp case Off => "off again" case On(level) => level
  }

  /** The pattern leaves out the field that Dart knows. */
  function OnlyName(panel: Panel): string {
    if panel.lamp.On? then
      match panel case Panel(_, "") => "unnamed" case Panel(_, name) => name
    else "none"
  }
}

module Open {
  import opened Held

  export
    reveals Desk
    provides Held, AfterTest, InCase, InPattern, Inside, Twice, Never, InPair

  /** The same datatype as Panel, and Dart can look into it. */
  datatype Desk = Desk(lamp: Lamp, name: string)

  function AfterTest(desk: Desk): string {
    if desk.lamp.On? then
      match desk.lamp case Off => "off" case On(level) => level
    else "none"
  }

  function InCase(desk: Desk): string {
    match desk.lamp
    case Off => "off"
    case On(_) => (match desk.lamp case Off => "off again" case On(level) => level)
  }

  function InPattern(desk: Desk): string {
    match desk
    case Desk(Off, _) => "off"
    case Desk(On(_), _) => (match desk.lamp case Off => "off again" case On(level) => level)
  }

  function Inside(desk: Desk): string {
    if desk.lamp.On? then
      match desk case Desk(Off, _) => "off" case Desk(On(level), _) => level
    else "none"
  }

  predicate Twice(desk: Desk, flag: bool) {
    desk.lamp.On? && (flag || desk.lamp.On?)
  }

  predicate Never(desk: Desk) {
    desk.lamp.On? && desk.lamp == Off
  }

  function InPair(pair: (Lamp, string)): string {
    if pair.0.On? then
      match pair.0 case Off => "off" case On(level) => level
    else pair.1
  }
}
