// Every generated class has a member `toString`, which would hide the type inside the class.
module Datatypes {
  datatype toString = Mk(a: bool)
}

module Constructors {
  datatype Shape = toString(a: bool) | Two
}

module Newtypes {
  newtype toString = v: int | 0 <= v <= 10
}

module Synonyms {
  type toString = seq<string>
}

module TypeParameters {
  datatype Box<toString> = Full(item: toString) | Empty
  function Same<toString>(item: toString): toString { item }
}
