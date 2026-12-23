// Dafny accepts a match without a case when it can prove that case never happens. Dart wants
// every case written out.
module Lamps {
  export
    reveals Lamp
    provides Describe

  datatype Lamp = On(level: string) | Off | Broken

  function Describe(lamp: Lamp): string {
    if lamp.Broken? then "broken" else Working(lamp)
  }

  function Working(lamp: Lamp): string
    requires !lamp.Broken?
  {
    match lamp
    case On(level) => level
    case Off => "off"
  }
}
