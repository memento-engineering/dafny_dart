// In Dart the variable would hide the type parameter that the types below it need.
module Names {
  function Pair<t>(x: t): seq<t> {
    var t := x;
    [t, t]
  }
}
