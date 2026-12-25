// A sequence construction is deferred, also where its function would compile as a lambda.
module Constructions {
  function Squares(n: int): seq<int> { if n < 0 then [] else seq(n, i => i * i) } // refused
}
