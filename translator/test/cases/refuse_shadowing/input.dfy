// A variable may not have the name of another variable in scope.
module Shadows {
  function Twice(name: string): string {
    var name := name + name;
    name
  }
}
