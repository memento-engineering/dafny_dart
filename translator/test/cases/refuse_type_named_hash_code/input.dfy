// Every generated class has a member `hashCode`, which would hide the type inside the class.
module Datatypes {
  datatype hashCode = Mk(a: bool)
}

module Constructors {
  datatype Shape = hashCode(a: bool) | Two
}

module Newtypes {
  newtype hashCode = v: int | 0 <= v <= 10
}

module Synonyms {
  type hashCode = seq<string>
}

module TypeParameters {
  datatype Box<hashCode> = Full(item: hashCode) | Empty
  function Same<hashCode>(item: hashCode): hashCode { item }
}
