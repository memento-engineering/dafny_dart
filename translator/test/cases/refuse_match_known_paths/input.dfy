// Every way in which Dart comes to know the constructor of what a match looks at.
module Known {
  datatype Option<T> = None | Some(value: T)

  function Get(option: Option<int>): int {
    match option case None => 0 case Some(value) => value
  }

  predicate Conjunction(option: Option<int>) {
    option.Some? && match option case None => false case Some(value) => value > 0
  }
  predicate Disjunction(option: Option<int>) {
    !option.Some? || match option case None => false case Some(value) => value > 0
  }
  predicate Implication(option: Option<int>) {
    option.Some? ==> match option case None => false case Some(value) => value > 0
  }
  function Variable(option: Option<int>): int {
    var present := option.Some?;
    if present then match option case None => 0 case Some(value) => value else 0
  }
  function Nested(option: Option<int>): int {
    match option
    case Some(_) => (match option case None => 0 case Some(value) => value)
    case None => 0
  }
  function Closure(option: Option<int>, items: seq<int>): bool {
    option.Some? && forall item <- items :: match option case None => false case Some(value) => value == item
  }
  function Condition(option: Option<int>, items: seq<int>): set<int> {
    set item <- items | option.Some? :: match option case None => item case Some(value) => value
  }
  function Built(number: int): int {
    match Some(number) case None => 0 case Some(value) => value
  }
  function Tuple(option: Option<int>, flag: bool): int {
    if option.None? then 0 else if option.Some? then
      (match (option, flag) case (None, _) => 0 case (Some(value), _) => value)
    else 0
  }
}
