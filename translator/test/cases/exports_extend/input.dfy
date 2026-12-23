// The default export set takes what it extends, and only that is public.
module Extends {
  export Base provides First
  export Unused provides Third
  export extends Base provides Second

  function First(text: string): string {
    text + Second("")
  }

  function Second(text: string): string {
    if text == "" then "-" else Third([text])
  }

  function Third(texts: seq<string>): string
    requires |texts| > 0
  {
    texts[0]
  }
}
