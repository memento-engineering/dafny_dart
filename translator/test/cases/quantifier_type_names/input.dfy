// Quantifier variables with the name of a Dart type. A closure's parameter has no type in front of
// it, so there the name gets an underscore; everywhere else it stays.
module TypeNames {
  datatype Reading = Reading(num: int, double: bool)

  predicate HasThree(nums: seq<int>) {
    exists num <- nums :: num == 3
  }

  predicate AllDoubled(doubles: seq<bool>, num: int) {
    forall double <- doubles :: double || num == 0
  }

  predicate Shared(pragmas: set<string>, others: seq<string>) {
    forall pragma <- pragmas :: exists num <- others :: num == pragma
  }

  function Doubles(nums: set<int>): set<int> {
    set num <- nums :: num + num
  }

  function Total(reading: Reading): int {
    var num := reading.num;
    if reading.double then num + num else num
  }
}
