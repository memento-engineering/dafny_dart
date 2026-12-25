// Dart gives a private field the type that a test found, as it does for a variable. So a match on a
// hidden field after a test on it is refused.
module Held {
  export provides Panel, AfterTest, InCase, InPattern, TestedInside, BoundInside

  datatype Lamp = Off | On(level: string)

  datatype Panel = Panel(lamp: Lamp)

  function AfterTest(panel: Panel): string {
    if panel.lamp.On? then
      match panel.lamp case Off => "off" case On(level) => level
    else "none"
  }

  function InCase(panel: Panel): string {
    match panel.lamp
    case Off => "off"
    case On(_) => (match panel.lamp case Off => "off" case On(level) => level)
  }

  function InPattern(panel: Panel): string {
    match panel
    case Panel(Off) => "off"
    case Panel(On(_)) => (match panel.lamp case Off => "off" case On(level) => level)
  }

  // The same holds when a match on the variable itself looks at the field.
  function TestedInside(panel: Panel): string {
    if panel.lamp.On? then
      match panel case Panel(Off) => "off" case Panel(On(level)) => level
    else "none"
  }

  function BoundInside(panel: Panel): string {
    if panel.lamp.On? then
      match panel case Panel(lamp) => (match lamp case Off => "off" case On(level) => level)
    else "none"
  }
}
