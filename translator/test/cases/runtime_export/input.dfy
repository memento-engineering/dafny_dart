// The library exports the runtime collection types that its public signatures name, so that a
// caller can write those types without depending on the runtime package. A type that only private
// declarations use is not exported.
module Index {
  export
    reveals Entry, Tags
    provides Single, IsTagged, Distinct

  type Tags = seq<string>

  datatype Entry = Entry(slug: string, tags: Tags)

  function Single(entry: Entry): map<string, Entry> {
    map[entry.slug := entry]
  }

  predicate IsTagged(entry: Entry, tag: string) {
    tag in entry.tags
  }

  function Slugs(entries: seq<Entry>): set<string> {
    set entry <- entries :: entry.slug
  }

  predicate Distinct(entries: seq<Entry>) {
    |Slugs(entries)| == |entries|
  }
}
