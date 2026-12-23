// Doc comments on the fields of a sealed class, on some enum values only, and on private
// declarations. Attributes that steer the verifier leave no trace.
module Places {
  export
    reveals Place, Season, Visit
    provides NameOf, Describe

  /** Somewhere to go. */
  datatype Place =
    | /** A place with a street. */
      Town(
        /** What people call it. */
        name: string,
        /** Its main street. */
        street: string
      )
    | /** A place without one. */
      Lake(
        /** The name on the map. */
        name: string
      )

  datatype Season =
    | Spring
    | /** The long days. */ Summer
    | Winter

  datatype Visit = Visit(
    place: Place, // An ordinary comment.
    /**
     * When it happened.
     *
     * Never [Winter].
     */
    season: Season
  )

  /** The name of [place]: a [Town] or a [Lake]. */
  function {:opaque} NameOf(place: Place): string {
    place.name
  }

  /** What to write about [visit]. It uses [Suffix]. */
  function {:induction false} Describe(visit: Visit): (text: string) {
    NameOf(visit.place) + Suffix(visit.season)
  }

  /** What [season] adds. */
  function Suffix(season: Season): string {
    match season
    case Summer => ", in the sun"
    case _ => ""
  }
}
