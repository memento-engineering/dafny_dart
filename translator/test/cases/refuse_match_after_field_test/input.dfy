// Dart gives a private field the type that a test found, as it does for a variable. So a match on a
// hidden field after a test on it is refused.
module Held {
  export provides Panel, AfterTest, InCase, InPattern, TestedInside, BoundInside, Frame, Nested, Fixture, Shared, Either, Post, Post.Glow, Post.Shine, Post.Reads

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

  // A hidden field of a hidden field.
  datatype Frame = Frame(panel: Panel)

  function Nested(frame: Frame): string {
    if frame.panel.lamp.On? then
      match frame.panel.lamp case Off => "off" case On(level) => level
    else "none"
  }

  // A hidden field that every constructor has.
  datatype Fixture = Wall(lamp: Lamp) | Floor(lamp: Lamp)

  function Shared(fixture: Fixture): string {
    if fixture.lamp.On? then
      match fixture.lamp case Off => "off" case On(level) => level
    else "none"
  }

  // What all alternatives of a pattern have in common.
  function Either(fixture: Fixture): string {
    match fixture
    case Wall(Off) | Floor(Off) => "off"
    case Wall(On(_)) | Floor(On(_)) => (match fixture.lamp case Off => "off" case On(level) => level)
  }

  // A hidden field of `this`, which Dart follows like one of a variable.
  datatype Post = Post(lamp: Lamp) {
    function Glow(): string {
      if lamp.On? then
        match lamp case Off => "off" case On(level) => level
      else "none"
    }

    function Shine(): string {
      if this.lamp.On? then
        match this.lamp case Off => "off" case On(level) => level
      else "none"
    }

    // The same for a match on `this` that looks at the field.
    function Reads(): string {
      if lamp.On? then
        match this case Post(Off) => "off" case Post(On(level)) => level
      else "none"
    }
  }
}
