/**
 * Doc comments that Markdown would misread: a map<string, int> outside code.
 *
 * In code, `map<string, int>` and ``seq<`T>`` stay, and so do [Group], [seq<int>] and
 * <https://dafny.org>; a [link<T>](https://dafny.org) has text. A `code span that
 * runs over<a> line` is text too. An escaped \<T> stays too, and 1 < 2 is no tag.
 */
module Markup {
  /** Groups a map<string, seq<int>> by key; </b> and <!-- this --> are text. */
  function Group(x: bool): bool { x }

  /**
   * Has code:
   *
   * ```dafny
   * var m: map<string, int>;
   * ```
   *
   *     set<int>
   *
   * After it, set<int> is text again.
   */
  function Code(x: bool): bool { x }

  /** Hidden: ‮back‬, zero​width, line end. Seen: café 😀. */
  function Hidden(x: bool): bool { x }

  datatype Box<T> = Box(
    /** A seq<T>. */
    items: seq<T>
  )
}
