// Methods and statements are outside the compiled subset, loops included.
module Sums {
  method Sum(numbers: seq<int>) returns (total: int) {
    total := 0;
    var i := 0;
    while i < |numbers| {
      total := total + numbers[i];
      i := i + 1;
    }
  }
}
