// After the test Dart gives the variable the type Some<bool>, and the None case is dead code.
module Tested {
  datatype Option<T> = None | Some(value: T)

  function Show(option: Option<bool>): string {
    if !option.Some? then "none"
    else
      match option
      case None => "none"
      case Some(true) =>
        var yes := "yes";
        yes + yes
      case Some(false) => "no"
  }
}
