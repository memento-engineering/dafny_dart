// Every module of a file lands in one Dart library. A default export set decides which
// declarations of its module are public; a module without one exports everything.
module Slugs {
  export
    reveals Slug, Path
    provides Join, IsRoot

  /** One part of a path. */
  type Slug = string

  type Path = seq<Slug>

  datatype Cursor = Cursor(done: Slug, todo: Path)

  function Join(path: Path): Slug {
    Finish(Cursor("", path))
  }

  function Finish(cursor: Cursor): Slug
    decreases |cursor.todo|
  {
    if |cursor.todo| == 0 then cursor.done
    else Finish(Cursor(cursor.done + "/" + cursor.todo[0], cursor.todo[1..]))
  }

  predicate IsRoot(path: Path) {
    |path| == 0
  }
}

module Registers {
  import Slugs

  datatype Register = Register(name: Slugs.Slug, paths: seq<Slugs.Path>)

  function Names(register: Register): seq<Slugs.Slug> {
    NamesOf(register.paths)
  }

  function NamesOf(paths: seq<Slugs.Path>): seq<Slugs.Slug> {
    if |paths| == 0 then [] else [Slugs.Join(paths[0])] + NamesOf(paths[1..])
  }

  predicate HasRoot(register: Register) {
    exists path <- register.paths :: Slugs.IsRoot(path)
  }
}
