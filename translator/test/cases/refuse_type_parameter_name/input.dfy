// In Dart the variable would hide the type parameter that the types below it need.
module Names {
  function Pair<t>(x: t): seq<t> {
    var t := x;
    [t, t]
  }

  // The type parameters of a datatype are in scope in the functions declared in it.
  datatype Box<t> = Box(content: t) {
    function Doubled(): seq<t> {
      var t := content;
      [t, t]
    }
  }
}
