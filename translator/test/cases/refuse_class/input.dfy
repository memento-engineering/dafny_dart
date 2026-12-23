// Classes and the heap are outside the compiled subset.
module Counters {
  class Counter {
    var count: int

    constructor ()
      ensures count == 0
    {
      count := 0;
    }
  }
}
