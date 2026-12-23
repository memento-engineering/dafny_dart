/**
 * Reading lists.
 *
 * A reading list holds titles and how far their reader got.
 */
module Reading {
  /** A page number. */
  newtype Page = n: int | 1 <= n <= 100000 witness 1

  /** A title, as printed on the cover. */
  type Title = string

  /** How far a reader got. */
  datatype Progress =
    | /** Not opened yet. */ Unread
    | /** Opened, and stopped at [page]. */ Started(page: Page)
    | /** Read to the end. */ Finished

  /** What to do with a title. */
  datatype Verdict =
    | /** Keep it on the list. */ Keep
    | /** Take it off the list. */ Discard

  /** One title and how far its reader got. */
  datatype Item = Item(
    /** The title on the cover. */
    title: Title,
    /** How far the reader got. */
    progress: Progress
  )

  /**
   * Whether [item] was read to the end.
   *
   * An item that is only [Started] does not count, whatever its page.
   * Use [Judge] to decide what to do with it.
   */
  function IsDone(item: Item): bool {
    item.progress.Finished?
  }

  /** What to do with [item]: [Keep] it until it is [Finished]. */
  function Judge(item: Item): Verdict {
    if IsDone(item) then Discard else Keep
  }

  // An ordinary comment is not a doc comment and is not carried over.
  function TitleOf(item: Item): Title {
    item.title
  }
}
