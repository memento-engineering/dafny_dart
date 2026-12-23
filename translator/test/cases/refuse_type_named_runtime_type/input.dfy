// Every generated class has a member `runtimeType`, which would hide the type inside the class.
module Datatypes {
  datatype runtimeType = Mk(a: bool)
}

module Constructors {
  datatype Shape = runtimeType(a: bool) | Two
}

module Newtypes {
  newtype runtimeType = v: int | 0 <= v <= 10
}

module Synonyms {
  type runtimeType = seq<string>
}

module TypeParameters {
  datatype Box<runtimeType> = Full(item: runtimeType) | Empty
  function Same<runtimeType>(item: runtimeType): runtimeType { item }
}
