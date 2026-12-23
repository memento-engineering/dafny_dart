// map<K, V> becomes ValueMap<K, V>.
module Maps {
  datatype Key = Key(scope: string, name: string)

  function Nothing(): map<string, string> {
    map[]
  }

  function One(key: string, value: string): map<string, string> {
    map[key := value]
  }

  function Answers(): map<string, bool> {
    map["yes" := true, "no" := false]
  }

  predicate Has(m: map<string, string>, key: string) {
    key in m
  }

  predicate Lacks(m: map<string, string>, key: string) {
    key !in m
  }

  function Get(m: map<string, string>, key: string): string {
    if key in m then m[key] else ""
  }

  function Put(m: map<string, string>, key: string, value: string): map<string, string> {
    m[key := value]
  }

  function KeysOf(m: map<string, string>): set<string> {
    m.Keys
  }

  function Size(m: map<string, string>): nat {
    |m|
  }

  predicate Same(a: map<string, string>, b: map<string, string>) {
    a == b
  }

  function Find(index: map<Key, string>, scope: string, name: string): string {
    if Key(scope, name) in index then index[Key(scope, name)] else ""
  }

  function ByPath(index: map<seq<string>, string>, path: seq<string>): string {
    if path in index then index[path] else ""
  }

  function Mark(names: seq<string>, seen: map<string, bool>): map<string, bool> {
    if |names| == 0 then seen else Mark(names[1..], seen[names[0] := names[0] in seen])
  }
}
