// A file with an include. Both files are verified, and their modules share one Dart library.
include "../../shared/slugs.dfy"

module Titles {
  import Slugs

  function Title(slugs: seq<string>): string {
    "# " + Slugs.First(slugs)
  }
}
