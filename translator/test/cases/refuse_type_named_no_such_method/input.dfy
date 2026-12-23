// Every generated class has a member `noSuchMethod`, which would hide the type inside the class.
module Datatypes {
  datatype noSuchMethod = Mk(a: bool)
}

module Constructors {
  datatype Shape = noSuchMethod(a: bool) | Two
}

module Newtypes {
  newtype noSuchMethod = v: int | 0 <= v <= 10
}

module Synonyms {
  type noSuchMethod = seq<string>
}

module TypeParameters {
  datatype Box<noSuchMethod> = Full(item: noSuchMethod) | Empty
  function Same<noSuchMethod>(item: noSuchMethod): noSuchMethod { item }
}
