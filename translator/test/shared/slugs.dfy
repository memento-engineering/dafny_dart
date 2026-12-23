// Included by the case `includes`. It is verified along with the file that includes it.
module Slugs {
  function First(slugs: seq<string>): string {
    if |slugs| == 0 then "" else slugs[0]
  }
}
