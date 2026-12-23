// Included by the checks in tool/test.sh. The index is out of range, and Dafny says so only when it is
// asked to verify included files.
module Unproved {
  function First(slugs: seq<string>): string {
    slugs[0]
  }
}
