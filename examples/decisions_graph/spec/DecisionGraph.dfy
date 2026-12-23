/**
 * The citation graph of one decision register.
 *
 * Entries cite each other by slug or by legacy id. This module resolves the citations, derives
 * which entries are still in force, and finds the entries that obsolete themselves through a
 * cycle.
 *
 * Reading files and parsing text happen outside: a status and every reference arrive here already
 * classified. Failures are values ([Result]), never exceptions.
 */
module DecisionGraph {

  // This file has two parts. Everything before "Specification" is compiled. Everything after it is
  // ghost: definitions and theorems that the verifier checks and the compiler erases.

  // The public API of the generated Dart. Every other declaration is private there.
  export
    reveals Option, Result, GraphError
    reveals Status, Reference, Entry
    reveals EdgeKind, Edge, PendingReason, PendingEdge
    reveals UnresolvedMode, Graph, Force, ObsoletesCycle
    provides BuildGraph
    provides FindEntry, EntryOf, OutgoingFrom, IncomingTo, PendingFrom, ObsoletedBy, UpdatedBy
    provides ForceOf, IsBinding
    provides ObsoletesCycles

  // ---------------------------------------------------------------------------------------------
  // Data
  // ---------------------------------------------------------------------------------------------

  /** A value that may be absent. */
  datatype Option<T> =
    | /** No value. */ None
    | /** The value [value]. */ Some(value: T)

  /** The outcome of an operation that can fail. */
  datatype Result<T> =
    | /** The operation succeeded with [value]. */ Ok(value: T)
    | /** The operation failed because of [error]. */ Err(error: GraphError)

  /** Why a graph could not be built, or why a query has no answer. */
  datatype GraphError =
    | /** The entries [first] and [second] both have the slug [slug]. */
      DuplicateSlug(slug: string, first: Entry, second: Entry)
    | /**
       * The legacy id [reference] of [second] already names [first]. The two are the same entry
       * when an entry's legacy id repeats its own slug.
       */
      DuplicateReference(reference: string, first: Entry, second: Entry)
    | /** The entry [source] cites [reference], which names no entry of the register. */
      UnresolvedReference(source: string, reference: string)
    | /** A query asked for [reference], which names no entry of the register. */
      UnknownReference(reference: string)
    | /** The status text [status] says nothing about force. */
      UnsupportedStatus(status: string)

  /** The status an entry declares, already parsed. */
  datatype Status =
    | /** Declared as `accepted`. */ StatusAccepted
    | /** Declared as `deprecated`. */ StatusDeprecated
    | /** Declared as `rejected`. */ StatusRejected
    | /** Declared as `superseded by ...`: a cached value that does not remove force by itself. */
      StatusSuperseded
    | /** Any other text, kept as written in [text]. */
      StatusUnsupported(text: string)

  /** A citation as written in an entry. */
  datatype Reference =
    | /** A slug or legacy id of this register. */
      LocalReference(text: string)
    | /** An entry of another register: the text contains `#`. */
      CrossRegisterReference(text: string)

  /** One entry of the register: the part of it that the graph reads. */
  datatype Entry = Entry(
    /** The entry's identity, unique within its register. */
    slug: string,
    /**
     * The file the entry came from. It identifies the entry in error messages, and no query reads
     * it.
     */
    file: string,
    /** An identifier kept from an older register, which also names the entry. */
    legacyId: Option<string>,
    /** The declared status. */
    status: Status,
    /** The entries this one replaces entirely. */
    obsoletes: seq<Reference>,
    /** The entries this one amends, which remain in force. */
    updates: seq<Reference>
  )

  /** The two authored relations between entries. */
  datatype EdgeKind =
    | /** The source entirely replaces the target. */ Obsoletes
    | /** The source amends a target that remains in force. */ Updates

  /** An authored citation whose target is an entry of this register. */
  datatype Edge = Edge(
    /** The slug of the entry that authored the edge. */
    source: string,
    /** The slug of the entry the edge resolves to. */
    target: string,
    /** The target as the source wrote it: a slug or a legacy id. */
    reference: string,
    /** Whether the source obsoletes or updates the target. */
    kind: EdgeKind
  )

  /** Why an authored citation is pending. */
  datatype PendingReason =
    | /** It cites another register. */ CrossRegister
    | /** It is local, and no entry has that slug or legacy id. */ Unresolved

  /** An authored citation without a target in this register. */
  datatype PendingEdge = PendingEdge(
    /** The slug of the entry that authored the edge. */
    source: string,
    /** The target as the source wrote it. */
    reference: string,
    /** Whether the source obsoletes or updates the target. */
    kind: EdgeKind,
    /** Why the edge is pending. */
    reason: PendingReason
  )

  /** What [BuildGraph] does with a local reference that names no entry. */
  datatype UnresolvedMode =
    | /** Fail on the first one. */ FailOnUnresolved
    | /** Keep each one as a pending edge with the reason [Unresolved]. */ KeepUnresolved

  /** The force of an entry, derived from the graph. */
  datatype Force =
    | /** The entry remains in force. */ Binding
    | /** A resolved obsoletes edge replaces the entry. */ Superseded
    | /** The entry is deprecated. */ Vacated
    | /** The entry is rejected. */ Rejected

  /** A register with its citations resolved. Build one with [BuildGraph]. */
  datatype Graph = Graph(
    /** The entries, in register order. */
    entries: seq<Entry>,
    /** The entry that each slug and each legacy id names. */
    references: map<string, Entry>,
    /** The resolved edges, in authored order. */
    edges: seq<Edge>,
    /** The pending edges, in authored order. */
    pendingEdges: seq<PendingEdge>
  )

  /** An entry that obsoletes itself, directly or through other entries. */
  datatype ObsoletesCycle = ObsoletesCycle(
    /** The slug of the entry. */
    entry: string,
    /**
     * The slugs of all entries that share a cycle with [entry], in register order. [entry] is one
     * of them.
     */
    members: seq<string>
  )

  /** One citation before resolution. */
  datatype AuthoredEdge = AuthoredEdge(
    /** The slug of the entry that authored the edge. */
    source: string,
    /** The target as parsed. */
    reference: Reference,
    /** Whether the source obsoletes or updates the target. */
    kind: EdgeKind
  )

  /** One step from an entry to another, both given by slug. */
  datatype Step = Step(
    /** Where the step starts. */
    from: string,
    /** Where the step ends. */
    to: string
  )

  // ---------------------------------------------------------------------------------------------
  // Building
  // ---------------------------------------------------------------------------------------------

  /**
   * Resolves the citations of [entries].
   *
   * Duplicate slugs are checked first, then legacy ids that already name an entry, then unresolved
   * local references, which fail only under [FailOnUnresolved]. Each check reports
   * the first offence in register order. An entry's obsoletes references come before its updates
   * references.
   */
  function BuildGraph(entries: seq<Entry>, mode: UnresolvedMode): Result<Graph> {
    match IndexSlugs(entries, map[])
    case Err(error) => Err(error)
    case Ok(bySlug) =>
      match IndexLegacyIds(entries, bySlug)
      case Err(error) => Err(error)
      case Ok(references) =>
        var authored := AuthoredEdges(entries);
        match FirstUnresolved(authored, references, mode)
        case Some(edge) => Err(UnresolvedReference(edge.source, edge.reference.text))
        case None =>
          Ok(Graph(entries, references, ResolvedEdges(authored, references),
                   PendingEdges(authored, references)))
  }

  /** Adds the slug of each of [entries] to [index], failing on the first slug already there. */
  function IndexSlugs(entries: seq<Entry>, index: map<string, Entry>): Result<map<string, Entry>> {
    if |entries| == 0 then Ok(index)
    else
      var entry := entries[0];
      if entry.slug in index then Err(DuplicateSlug(entry.slug, index[entry.slug], entry))
      else IndexSlugs(entries[1..], index[entry.slug := entry])
  }

  /** Adds the legacy id of each of [entries] to [index], failing on the first one already there. */
  function IndexLegacyIds(entries: seq<Entry>, index: map<string, Entry>): Result<map<string, Entry>> {
    if |entries| == 0 then Ok(index)
    else
      var entry := entries[0];
      match entry.legacyId
      case None => IndexLegacyIds(entries[1..], index)
      case Some(id) =>
        if id in index then Err(DuplicateReference(id, index[id], entry))
        else IndexLegacyIds(entries[1..], index[id := entry])
  }

  /** Every citation of [entries], entry by entry, obsoletes before updates. */
  function AuthoredEdges(entries: seq<Entry>): seq<AuthoredEdge> {
    if |entries| == 0 then []
    else
      var entry := entries[0];
      AuthoredFrom(entry.slug, entry.obsoletes, Obsoletes)
      + AuthoredFrom(entry.slug, entry.updates, Updates)
      + AuthoredEdges(entries[1..])
  }

  /** The citations of one entry and one kind, in the order written. */
  function AuthoredFrom(source: string, references: seq<Reference>, kind: EdgeKind): seq<AuthoredEdge> {
    if |references| == 0 then []
    else [AuthoredEdge(source, references[0], kind)] + AuthoredFrom(source, references[1..], kind)
  }

  /** Whether [reference] is local and absent from [index]. */
  predicate IsUnresolved(reference: Reference, index: map<string, Entry>) {
    match reference
    case CrossRegisterReference(_) => false
    case LocalReference(text) => text !in index
  }

  /** The first unresolved citation when [mode] forbids them, and none otherwise. */
  function FirstUnresolved(authored: seq<AuthoredEdge>, index: map<string, Entry>, mode: UnresolvedMode)
    : Option<AuthoredEdge>
  {
    if mode == KeepUnresolved || |authored| == 0 then None
    else if IsUnresolved(authored[0].reference, index) then Some(authored[0])
    else FirstUnresolved(authored[1..], index, mode)
  }

  /** The citations that resolve through [index], in order. */
  function ResolvedEdges(authored: seq<AuthoredEdge>, index: map<string, Entry>): seq<Edge> {
    if |authored| == 0 then []
    else ResolvedEdge(authored[0], index) + ResolvedEdges(authored[1..], index)
  }

  /** The edge that [authored] resolves to, or nothing. */
  function ResolvedEdge(authored: AuthoredEdge, index: map<string, Entry>): seq<Edge> {
    match authored.reference
    case CrossRegisterReference(_) => []
    case LocalReference(text) =>
      if text in index then [Edge(authored.source, index[text].slug, text, authored.kind)] else []
  }

  /** The citations that do not resolve through [index], in order. */
  function PendingEdges(authored: seq<AuthoredEdge>, index: map<string, Entry>): seq<PendingEdge> {
    if |authored| == 0 then []
    else PendingFor(authored[0], index) + PendingEdges(authored[1..], index)
  }

  /** The pending edge that [authored] leaves, or nothing. */
  function PendingFor(authored: AuthoredEdge, index: map<string, Entry>): seq<PendingEdge> {
    match authored.reference
    case CrossRegisterReference(text) =>
      [PendingEdge(authored.source, text, authored.kind, CrossRegister)]
    case LocalReference(text) =>
      if text in index then [] else [PendingEdge(authored.source, text, authored.kind, Unresolved)]
  }

  // ---------------------------------------------------------------------------------------------
  // Queries
  // ---------------------------------------------------------------------------------------------

  /** The entry that the slug or legacy id [reference] names, if there is one. */
  function FindEntry(graph: Graph, reference: string): Option<Entry> {
    if reference in graph.references then Some(graph.references[reference]) else None
  }

  /** The entry that [reference] names, or [UnknownReference]. */
  function EntryOf(graph: Graph, reference: string): Result<Entry> {
    match FindEntry(graph, reference)
    case Some(entry) => Ok(entry)
    case None => Err(UnknownReference(reference))
  }

  /** The resolved edges that [reference] authored, of [kind] or of both kinds. */
  function OutgoingFrom(graph: Graph, reference: string, kind: Option<EdgeKind>): Result<seq<Edge>> {
    match EntryOf(graph, reference)
    case Err(error) => Err(error)
    case Ok(entry) => Ok(EdgesFrom(graph.edges, entry.slug, kind))
  }

  /** The resolved edges that target [reference], of [kind] or of both kinds. */
  function IncomingTo(graph: Graph, reference: string, kind: Option<EdgeKind>): Result<seq<Edge>> {
    match EntryOf(graph, reference)
    case Err(error) => Err(error)
    case Ok(entry) => Ok(EdgesTo(graph.edges, entry.slug, kind))
  }

  /** The pending edges that [reference] authored, of [kind] or of both kinds. */
  function PendingFrom(graph: Graph, reference: string, kind: Option<EdgeKind>): Result<seq<PendingEdge>> {
    match EntryOf(graph, reference)
    case Err(error) => Err(error)
    case Ok(entry) => Ok(PendingEdgesFrom(graph.pendingEdges, entry.slug, kind))
  }

  /** The slugs of the entries that entirely replace [reference], one for each edge. */
  function ObsoletedBy(graph: Graph, reference: string): Result<seq<string>> {
    match IncomingTo(graph, reference, Some(Obsoletes))
    case Err(error) => Err(error)
    case Ok(edges) => Ok(Sources(edges))
  }

  /** The slugs of the entries that amend [reference], one for each edge. */
  function UpdatedBy(graph: Graph, reference: string): Result<seq<string>> {
    match IncomingTo(graph, reference, Some(Updates))
    case Err(error) => Err(error)
    case Ok(edges) => Ok(Sources(edges))
  }

  /**
   * The force of [reference].
   *
   * A resolved obsoletes edge wins over the declared status. A `superseded by ...` status without
   * such an edge is stale, so the entry still binds.
   */
  function ForceOf(graph: Graph, reference: string): Result<Force> {
    match EntryOf(graph, reference)
    case Err(error) => Err(error)
    case Ok(entry) =>
      if IsObsoleted(graph.edges, entry.slug) then Ok(Superseded)
      else
        match entry.status
        case StatusAccepted => Ok(Binding)
        case StatusSuperseded => Ok(Binding)
        case StatusDeprecated => Ok(Vacated)
        case StatusRejected => Ok(Rejected)
        case StatusUnsupported(text) => Err(UnsupportedStatus(text))
  }

  /** Whether [reference] remains in force. It fails when [ForceOf] fails. */
  function IsBinding(graph: Graph, reference: string): Result<bool> {
    match ForceOf(graph, reference)
    case Err(error) => Err(error)
    case Ok(force) => Ok(force == Binding)
  }

  /** Whether one of [edges] obsoletes the entry [slug]. */
  predicate IsObsoleted(edges: seq<Edge>, slug: string) {
    exists edge <- edges :: edge.kind == Obsoletes && edge.target == slug
  }

  /** Whether the filter [wanted] admits [kind]. No filter admits both kinds. */
  predicate Admits(wanted: Option<EdgeKind>, kind: EdgeKind) {
    match wanted
    case None => true
    case Some(only) => only == kind
  }

  /** The [edges] with the source [slug] that [kind] admits, in order. */
  function EdgesFrom(edges: seq<Edge>, slug: string, kind: Option<EdgeKind>): seq<Edge> {
    if |edges| == 0 then []
    else if edges[0].source == slug && Admits(kind, edges[0].kind)
    then [edges[0]] + EdgesFrom(edges[1..], slug, kind)
    else EdgesFrom(edges[1..], slug, kind)
  }

  /** The [edges] with the target [slug] that [kind] admits, in order. */
  function EdgesTo(edges: seq<Edge>, slug: string, kind: Option<EdgeKind>): seq<Edge> {
    if |edges| == 0 then []
    else if edges[0].target == slug && Admits(kind, edges[0].kind)
    then [edges[0]] + EdgesTo(edges[1..], slug, kind)
    else EdgesTo(edges[1..], slug, kind)
  }

  /** The pending [edges] with the source [slug] that [kind] admits, in order. */
  function PendingEdgesFrom(edges: seq<PendingEdge>, slug: string, kind: Option<EdgeKind>): seq<PendingEdge> {
    if |edges| == 0 then []
    else if edges[0].source == slug && Admits(kind, edges[0].kind)
    then [edges[0]] + PendingEdgesFrom(edges[1..], slug, kind)
    else PendingEdgesFrom(edges[1..], slug, kind)
  }

  /** The source of each of [edges], in order. */
  function Sources(edges: seq<Edge>): seq<string> {
    if |edges| == 0 then [] else [edges[0].source] + Sources(edges[1..])
  }

  // ---------------------------------------------------------------------------------------------
  // Cycles
  // ---------------------------------------------------------------------------------------------

  /**
   * Every entry that lies on a cycle of resolved obsoletes edges, in register order.
   *
   * An entry that is superseded by an entry on a cycle, but does not lie on one, is not listed.
   * Updates edges and pending edges never form a cycle.
   */
  function ObsoletesCycles(graph: Graph): seq<ObsoletesCycle> {
    CyclesThrough(graph.entries, graph.entries, ObsoletesSteps(graph.edges), ObsoletedBySteps(graph.edges))
  }

  /**
   * The cycles through each of [candidates]. [forward] holds the obsoletes steps, [backward] the
   * same steps reversed, and [entries] is the whole register.
   */
  function CyclesThrough(candidates: seq<Entry>, entries: seq<Entry>, forward: set<Step>, backward: set<Step>)
    : seq<ObsoletesCycle>
  {
    if |candidates| == 0 then []
    else
      var slug := candidates[0].slug;
      var after := ReachableFrom(forward, slug);
      var rest := CyclesThrough(candidates[1..], entries, forward, backward);
      if slug in after
      then [ObsoletesCycle(slug, SlugsIn(entries, after * ReachableFrom(backward, slug)))] + rest
      else rest
  }

  /** The steps from each obsoleting entry to the entry it obsoletes. */
  function ObsoletesSteps(edges: seq<Edge>): set<Step> {
    set edge <- edges | edge.kind == Obsoletes :: Step(edge.source, edge.target)
  }

  /** The steps from each obsoleted entry to the entry that obsoletes it. */
  function ObsoletedBySteps(edges: seq<Edge>): set<Step> {
    set edge <- edges | edge.kind == Obsoletes :: Step(edge.target, edge.source)
  }

  /** Every slug that one or more of [steps] lead to from [slug]. */
  function ReachableFrom(steps: set<Step>, slug: string): set<string> {
    Closure(steps, Next(steps, {slug}), {})
  }

  /** Every slug that one of [steps] leads to from a member of [slugs]. */
  function Next(steps: set<Step>, slugs: set<string>): set<string>
    ensures Next(steps, slugs) <= Ends(steps)
  {
    set step <- steps | step.from in slugs :: step.to
  }

  /** [seen], [frontier], and everything that [steps] lead to from [frontier], one level at a time. */
  function Closure(steps: set<Step>, frontier: set<string>, seen: set<string>): set<string>
    decreases Ends(steps) + frontier - seen
  {
    if frontier <= seen then seen
    else Closure(steps, Next(steps, frontier - seen), seen + frontier)
  }

  /** The slugs of those [entries] whose slug is in [slugs], in register order. */
  function SlugsIn(entries: seq<Entry>, slugs: set<string>): seq<string> {
    if |entries| == 0 then []
    else if entries[0].slug in slugs then [entries[0].slug] + SlugsIn(entries[1..], slugs)
    else SlugsIn(entries[1..], slugs)
  }

  // =============================================================================================
  // Specification (ghost from here on)
  // =============================================================================================

  /** Every slug that some step ends at. */
  ghost function Ends(steps: set<Step>): set<string> {
    set step <- steps :: step.to
  }

  // --- What makes a register well formed -------------------------------------------------------

  /** Whether [entry] answers to [reference]. */
  ghost predicate NamedBy(entry: Entry, reference: string) {
    entry.slug == reference || entry.legacyId == Some(reference)
  }

  ghost predicate DistinctSlugs(entries: seq<Entry>) {
    forall i, j | 0 <= i < j < |entries| :: entries[i].slug != entries[j].slug
  }

  /** The legacy id of entry [j], if any, is no entry's slug and no earlier entry's legacy id. */
  ghost predicate FreshLegacyId(entries: seq<Entry>, j: nat)
    requires j < |entries|
  {
    entries[j].legacyId.Some? ==>
      && (forall i | 0 <= i < |entries| :: entries[i].slug != entries[j].legacyId.value)
      && (forall i | 0 <= i < j :: entries[i].legacyId != entries[j].legacyId)
  }

  ghost predicate FreshLegacyIds(entries: seq<Entry>, n: nat)
    requires n <= |entries|
  {
    forall j: nat | j < n :: FreshLegacyId(entries, j)
  }

  /** No two entries, and no entry twice, answer to one reference. */
  ghost predicate WellNamed(entries: seq<Entry>) {
    DistinctSlugs(entries) && FreshLegacyIds(entries, |entries|)
  }

  ghost function ReferencesOf(entry: Entry, kind: EdgeKind): seq<Reference> {
    if kind == Obsoletes then entry.obsoletes else entry.updates
  }

  /** [references] maps exactly the slugs and legacy ids of [entries], each to its entry. */
  ghost predicate IsIndex(entries: seq<Entry>, references: map<string, Entry>) {
    && (forall r | r in references :: references[r] in entries && NamedBy(references[r], r))
    && (forall e, r | e in entries && NamedBy(e, r) :: r in references && references[r] == e)
  }

  /** [edge] resolves a citation that one of [entries] wrote. */
  ghost predicate IsAuthoredEdge(entries: seq<Entry>, edge: Edge) {
    exists source, target ::
      && source in entries && target in entries
      && edge.source == source.slug && edge.target == target.slug
      && NamedBy(target, edge.reference)
      && LocalReference(edge.reference) in ReferencesOf(source, edge.kind)
  }

  /** [edge] is a citation that one of [entries] wrote and that names none of them. */
  ghost predicate IsAuthoredPending(entries: seq<Entry>, edge: PendingEdge) {
    exists source ::
      && source in entries && edge.source == source.slug
      && match edge.reason
         case CrossRegister => CrossRegisterReference(edge.reference) in ReferencesOf(source, edge.kind)
         case Unresolved =>
           && LocalReference(edge.reference) in ReferencesOf(source, edge.kind)
           && forall e | e in entries :: !NamedBy(e, edge.reference)
  }

  /** What [BuildGraph] guarantees about a graph it returns. */
  ghost predicate Valid(graph: Graph) {
    && WellNamed(graph.entries)
    && IsIndex(graph.entries, graph.references)
    && (forall edge | edge in graph.edges :: IsAuthoredEdge(graph.entries, edge))
    && (forall edge | edge in graph.pendingEdges :: IsAuthoredPending(graph.entries, edge))
  }

  // --- Resolution ------------------------------------------------------------------------------

  ghost predicate IsSlugIndex(entries: seq<Entry>, index: map<string, Entry>) {
    && (forall e | e in entries :: e.slug in index && index[e.slug] == e)
    && (forall k | k in index :: index[k] in entries && index[k].slug == k)
  }

  /** [second] is the first entry to repeat a slug, and [first] is the earlier entry that has it. */
  ghost predicate FirstDuplicateSlug(entries: seq<Entry>, slug: string, first: Entry, second: Entry) {
    exists i: nat, j: nat ::
      && i < j < |entries| && entries[i] == first && entries[j] == second
      && first.slug == slug && second.slug == slug && DistinctSlugs(entries[..j])
  }

  /** The state of the legacy id index after the first [n] entries. */
  ghost predicate IsPartialIndex(entries: seq<Entry>, n: nat, index: map<string, Entry>)
    requires n <= |entries|
  {
    && (forall e | e in entries :: e.slug in index && index[e.slug] == e)
    && (forall i: nat | i < n && entries[i].legacyId.Some? ::
          entries[i].legacyId.value in index && index[entries[i].legacyId.value] == entries[i])
    && (forall k | k in index ::
          || (index[k] in entries && index[k].slug == k)
          || (exists i: nat :: i < n && entries[i] == index[k] && entries[i].legacyId == Some(k)))
  }

  /**
   * [second] is the first entry whose legacy id was taken, and [first] is the entry that has it:
   * any entry with that slug, or else an earlier entry with that legacy id.
   */
  ghost predicate FirstDuplicateReference(entries: seq<Entry>, reference: string, first: Entry, second: Entry) {
    exists j: nat ::
      && j < |entries| && entries[j] == second && second.legacyId == Some(reference)
      && FreshLegacyIds(entries, j)
      && ((first in entries && first.slug == reference)
          || exists i: nat :: i < j && entries[i] == first && first.legacyId == Some(reference))
  }

  /** [error] is the first duplicate slug of [entries]. */
  ghost predicate IsSlugError(entries: seq<Entry>, error: GraphError) {
    error.DuplicateSlug? && FirstDuplicateSlug(entries, error.slug, error.first, error.second)
  }

  /** [error] is the first duplicate reference of [entries]. */
  ghost predicate IsReferenceError(entries: seq<Entry>, error: GraphError) {
    error.DuplicateReference? && FirstDuplicateReference(entries, error.reference, error.first, error.second)
  }

  lemma IndexSlugsSpec(done: seq<Entry>, rest: seq<Entry>, index: map<string, Entry>)
    requires DistinctSlugs(done) && IsSlugIndex(done, index)
    ensures match IndexSlugs(rest, index)
            case Ok(m) => DistinctSlugs(done + rest) && IsSlugIndex(done + rest, m)
            case Err(error) => IsSlugError(done + rest, error)
    decreases rest
  {
    if |rest| == 0 {
      assert done + rest == done;
    } else {
      var entry := rest[0];
      var all := done + rest;
      if entry.slug in index {
        var i :| 0 <= i < |done| && done[i] == index[entry.slug];
        assert all[..|done|] == done;
        assert all[i] == index[entry.slug] && all[|done|] == entry;
      } else {
        assert done + [entry] + rest[1..] == all;
        IndexSlugsSpec(done + [entry], rest[1..], index[entry.slug := entry]);
      }
    }
  }

  lemma IndexLegacyIdsSpec(entries: seq<Entry>, n: nat, index: map<string, Entry>)
    requires n <= |entries| && FreshLegacyIds(entries, n) && IsPartialIndex(entries, n, index)
    ensures match IndexLegacyIds(entries[n..], index)
            case Ok(m) => FreshLegacyIds(entries, |entries|) && IsPartialIndex(entries, |entries|, m)
            case Err(error) => IsReferenceError(entries, error)
    decreases |entries| - n
  {
    if n < |entries| {
      var entry := entries[n];
      assert entries[n..][0] == entry && entries[n..][1..] == entries[n + 1..];
      match entry.legacyId
      case None =>
        IndexLegacyIdsSpec(entries, n + 1, index);
      case Some(id) =>
        if id !in index {
          assert FreshLegacyId(entries, n);
          var index' := index[id := entry];
          forall k | k in index'
            ensures || (index'[k] in entries && index'[k].slug == k)
                    || (exists i: nat :: i < n + 1 && entries[i] == index'[k] && entries[i].legacyId == Some(k))
          {
            if k == id { assert entries[n] == index'[k]; }
          }
          IndexLegacyIdsSpec(entries, n + 1, index');
        }
    }
  }

  lemma PartialIndexIsIndex(entries: seq<Entry>, references: map<string, Entry>)
    requires IsPartialIndex(entries, |entries|, references)
    ensures IsIndex(entries, references)
  {
    forall e, r | e in entries && NamedBy(e, r)
      ensures r in references && references[r] == e
    {
      var i: nat :| i < |entries| && entries[i] == e;
    }
  }

  // --- Edges -----------------------------------------------------------------------------------

  ghost predicate IsAuthored(entries: seq<Entry>, authored: AuthoredEdge) {
    exists source ::
      source in entries && authored.source == source.slug
      && authored.reference in ReferencesOf(source, authored.kind)
  }

  lemma AuthoredFromSpec(source: string, references: seq<Reference>, kind: EdgeKind)
    ensures forall a :: a in AuthoredFrom(source, references, kind)
                        <==> a.source == source && a.kind == kind && a.reference in references
  {
    if |references| > 0 {
      AuthoredFromSpec(source, references[1..], kind);
      assert references == [references[0]] + references[1..];
    }
  }

  lemma AuthoredEdgesSpec(entries: seq<Entry>)
    ensures forall a :: a in AuthoredEdges(entries) <==> IsAuthored(entries, a)
  {
    if |entries| > 0 {
      var entry := entries[0];
      AuthoredFromSpec(entry.slug, entry.obsoletes, Obsoletes);
      AuthoredFromSpec(entry.slug, entry.updates, Updates);
      AuthoredEdgesSpec(entries[1..]);
      assert entries == [entry] + entries[1..];
      forall a ensures a in AuthoredEdges(entries) <==> IsAuthored(entries, a) {
        if a in AuthoredEdges(entries[1..]) {
          var source :| source in entries[1..] && a.source == source.slug
                        && a.reference in ReferencesOf(source, a.kind);
          assert source in entries;
        }
        if IsAuthored(entries, a) {
          var source :| source in entries && a.source == source.slug
                        && a.reference in ReferencesOf(source, a.kind);
          if source != entry {
            assert source in entries[1..];
            assert IsAuthored(entries[1..], a);
          }
        }
        if a in AuthoredFrom(entry.slug, entry.obsoletes, Obsoletes)
           || a in AuthoredFrom(entry.slug, entry.updates, Updates) {
          assert entry in entries && a.reference in ReferencesOf(entry, a.kind);
        }
      }
    }
  }

  lemma ResolvedEdgesSpec(authored: seq<AuthoredEdge>, index: map<string, Entry>)
    ensures forall edge :: edge in ResolvedEdges(authored, index)
              <==> exists a :: a in authored && edge in ResolvedEdge(a, index)
  {
    if |authored| > 0 {
      ResolvedEdgesSpec(authored[1..], index);
      assert authored == [authored[0]] + authored[1..];
    }
  }

  lemma PendingEdgesSpec(authored: seq<AuthoredEdge>, index: map<string, Entry>)
    ensures forall edge :: edge in PendingEdges(authored, index)
              <==> exists a :: a in authored && edge in PendingFor(a, index)
  {
    if |authored| > 0 {
      PendingEdgesSpec(authored[1..], index);
      assert authored == [authored[0]] + authored[1..];
    }
  }

  /** [edge] is the first citation, in authored order, that is local and names no entry. */
  ghost predicate IsFirstUnresolved(entries: seq<Entry>, authored: seq<AuthoredEdge>, edge: AuthoredEdge) {
    exists k: nat ::
      && k < |authored| && authored[k] == edge && NamesNothing(entries, edge.reference)
      && forall i: nat | i < k :: !NamesNothing(entries, authored[i].reference)
  }

  ghost predicate NamesNothing(entries: seq<Entry>, reference: Reference) {
    reference.LocalReference? && forall e | e in entries :: !NamedBy(e, reference.text)
  }

  lemma FirstUnresolvedSpec(entries: seq<Entry>, authored: seq<AuthoredEdge>, index: map<string, Entry>, mode: UnresolvedMode)
    requires IsIndex(entries, index)
    ensures match FirstUnresolved(authored, index, mode)
            case Some(edge) => mode == FailOnUnresolved && IsFirstUnresolved(entries, authored, edge)
            case None => mode == KeepUnresolved || forall a | a in authored :: !NamesNothing(entries, a.reference)
  {
    if mode == FailOnUnresolved && |authored| > 0 {
      var head := authored[0];
      assert IsUnresolved(head.reference, index) <==> NamesNothing(entries, head.reference) by {
        if head.reference.LocalReference? && head.reference.text in index {
          assert NamedBy(index[head.reference.text], head.reference.text);
        }
      }
      if IsUnresolved(head.reference, index) {
        assert authored[0] == head;
      } else {
        var rest := authored[1..];
        FirstUnresolvedSpec(entries, rest, index, mode);
        match FirstUnresolved(rest, index, mode)
        case Some(edge) =>
          var k: nat :| k < |rest| && rest[k] == edge && NamesNothing(entries, edge.reference)
                        && forall i: nat | i < k :: !NamesNothing(entries, rest[i].reference);
          assert authored[k + 1] == edge;
          forall i: nat | i < k + 1 ensures !NamesNothing(entries, authored[i].reference) {
            if i > 0 { assert authored[i] == rest[i - 1]; }
          }
        case None =>
          assert authored == [head] + rest;
      }
    }
  }

  // --- Theorems about building -----------------------------------------------------------------

  ghost predicate LegacyIdsIndexed(entries: seq<Entry>, bySlug: map<string, Entry>) {
    match IndexLegacyIds(entries, bySlug)
    case Err(error) => IsReferenceError(entries, error)
    case Ok(references) => WellNamed(entries) && IsIndex(entries, references)
  }

  /** The index facts that every theorem about [BuildGraph] starts from. */
  lemma IndexSpec(entries: seq<Entry>)
    ensures var slugs := IndexSlugs(entries, map[]);
            if slugs.Ok? then DistinctSlugs(entries) && LegacyIdsIndexed(entries, slugs.value)
            else IsSlugError(entries, slugs.error)
  {
    IndexSlugsSpec([], entries, map[]);
    assert [] + entries == entries;
    var slugs := IndexSlugs(entries, map[]);
    if slugs.Ok? {
      assert entries[0..] == entries;
      IndexLegacyIdsSpec(entries, 0, slugs.value);
      var references := IndexLegacyIds(entries, slugs.value);
      if references.Ok? {
        PartialIndexIsIndex(entries, references.value);
      }
    }
  }

  /**
   * Structure: a built graph keeps its entries, has unique slugs and unambiguous references, and
   * holds exactly the resolved citations as edges and exactly the others as pending edges.
   */
  lemma BuiltGraphIsValid(entries: seq<Entry>, mode: UnresolvedMode)
    requires BuildGraph(entries, mode).Ok?
    ensures var graph := BuildGraph(entries, mode).value;
            && graph.entries == entries
            && Valid(graph)
            && (forall edge :: edge in graph.edges <==> IsAuthoredEdge(entries, edge))
            && (forall edge :: edge in graph.pendingEdges <==> IsAuthoredPending(entries, edge))
            && (mode == FailOnUnresolved ==> forall edge | edge in graph.pendingEdges :: edge.reason == CrossRegister)
  {
    IndexSpec(entries);
    var graph := BuildGraph(entries, mode).value;
    var authored := AuthoredEdges(entries);
    var index := graph.references;
    AuthoredEdgesSpec(entries);
    ResolvedEdgesSpec(authored, index);
    PendingEdgesSpec(authored, index);
    FirstUnresolvedSpec(entries, authored, index, mode);
    forall edge ensures edge in graph.edges <==> IsAuthoredEdge(entries, edge) {
      if edge in graph.edges {
        var a :| a in authored && edge in ResolvedEdge(a, index);
        assert IsAuthored(entries, a);
        assert index[edge.reference] in entries;
      }
      if IsAuthoredEdge(entries, edge) {
        var source, target :| source in entries && target in entries
          && edge.source == source.slug && edge.target == target.slug
          && NamedBy(target, edge.reference)
          && LocalReference(edge.reference) in ReferencesOf(source, edge.kind);
        var a := AuthoredEdge(edge.source, LocalReference(edge.reference), edge.kind);
        assert IsAuthored(entries, a);
        assert edge in ResolvedEdge(a, index);
      }
    }
    forall edge ensures edge in graph.pendingEdges <==> IsAuthoredPending(entries, edge) {
      if edge in graph.pendingEdges {
        var a :| a in authored && edge in PendingFor(a, index);
        assert IsAuthored(entries, a);
      }
      if IsAuthoredPending(entries, edge) {
        var source :| source in entries && edge.source == source.slug
          && match edge.reason
             case CrossRegister => CrossRegisterReference(edge.reference) in ReferencesOf(source, edge.kind)
             case Unresolved =>
               && LocalReference(edge.reference) in ReferencesOf(source, edge.kind)
               && forall e | e in entries :: !NamedBy(e, edge.reference);
        var reference := if edge.reason == CrossRegister
                         then CrossRegisterReference(edge.reference) else LocalReference(edge.reference);
        var a := AuthoredEdge(edge.source, reference, edge.kind);
        assert IsAuthored(entries, a);
        assert edge in PendingFor(a, index);
      }
    }
    if mode == FailOnUnresolved {
      forall edge | edge in graph.pendingEdges ensures edge.reason == CrossRegister {
        var a :| a in authored && edge in PendingFor(a, index);
        assert !NamesNothing(entries, a.reference);
        if edge.reason == Unresolved {
          assert forall e | e in entries :: !NamedBy(e, edge.reference);
        }
      }
    }
  }

  /** [error] cites the first unresolved local reference of a register without duplicates. */
  ghost predicate IsReferenceMissing(entries: seq<Entry>, error: GraphError) {
    && error.UnresolvedReference?
    && WellNamed(entries)
    && exists kind :: IsFirstUnresolved(entries, AuthoredEdges(entries),
                                        AuthoredEdge(error.source, LocalReference(error.reference), kind))
  }

  /**
   * Which error wins, and which entries it names: a duplicate slug, else a duplicate reference,
   * else an unresolved reference, and always the first one in register order.
   */
  lemma BuildErrorIsFirst(entries: seq<Entry>, mode: UnresolvedMode)
    requires BuildGraph(entries, mode).Err?
    ensures var error := BuildGraph(entries, mode).error;
            || IsSlugError(entries, error)
            || (DistinctSlugs(entries) && IsReferenceError(entries, error))
            || (mode == FailOnUnresolved && IsReferenceMissing(entries, error))
  {
    IndexSpec(entries);
    var slugs := IndexSlugs(entries, map[]);
    if slugs.Ok? {
      var references := IndexLegacyIds(entries, slugs.value);
      if references.Ok? {
        var authored := AuthoredEdges(entries);
        FirstUnresolvedSpec(entries, authored, references.value, mode);
        var edge := FirstUnresolved(authored, references.value, mode).value;
        assert edge == AuthoredEdge(edge.source, LocalReference(edge.reference.text), edge.kind);
      }
    }
  }

  /** Building succeeds exactly for a well named register whose local references all resolve, if they must. */
  lemma BuildSucceedsIff(entries: seq<Entry>, mode: UnresolvedMode)
    ensures BuildGraph(entries, mode).Ok? <==>
            && WellNamed(entries)
            && (mode == KeepUnresolved
                || forall a | a in AuthoredEdges(entries) :: !NamesNothing(entries, a.reference))
  {
    IndexSpec(entries);
    if BuildGraph(entries, mode).Ok? {
      FirstUnresolvedSpec(entries, AuthoredEdges(entries), BuildGraph(entries, mode).value.references, mode);
    } else {
      BuildErrorIsFirst(entries, mode);
      var error := BuildGraph(entries, mode).error;
      if IsSlugError(entries, error) {
        assert !DistinctSlugs(entries);
      } else if IsReferenceError(entries, error) {
        var j: nat :| j < |entries| && entries[j] == error.second
                      && error.second.legacyId == Some(error.reference)
                      && ((error.first in entries && error.first.slug == error.reference)
                          || exists i: nat :: i < j && entries[i] == error.first
                                              && error.first.legacyId == Some(error.reference));
        assert !FreshLegacyId(entries, j);
      } else {
        var kind :| IsFirstUnresolved(entries, AuthoredEdges(entries),
                                      AuthoredEdge(error.source, LocalReference(error.reference), kind));
        var edge := AuthoredEdge(error.source, LocalReference(error.reference), kind);
        assert edge in AuthoredEdges(entries) && NamesNothing(entries, edge.reference);
      }
    }
  }

  /** In a valid graph a reference names at most one position, so a slug identifies an entry. */
  lemma ReferencesAreUnambiguous(graph: Graph, i: nat, j: nat, reference: string)
    requires Valid(graph) && i < |graph.entries| && j < |graph.entries|
    requires NamedBy(graph.entries[i], reference) && NamedBy(graph.entries[j], reference)
    ensures i == j
  {
    assert FreshLegacyId(graph.entries, i) && FreshLegacyId(graph.entries, j);
  }

  /** Lookup finds exactly the entry that has the reference as its slug or legacy id. */
  lemma FindEntryFindsNamed(graph: Graph, reference: string)
    requires Valid(graph)
    ensures forall e :: FindEntry(graph, reference) == Some(e) <==> e in graph.entries && NamedBy(e, reference)
  {
  }

  /** The target of an edge is the one entry that its reference names. */
  lemma EdgeTargetIsNamed(graph: Graph, edge: Edge)
    requires Valid(graph) && edge in graph.edges
    ensures exists source :: source in graph.entries && source.slug == edge.source
    ensures FindEntry(graph, edge.reference).Some?
    ensures FindEntry(graph, edge.reference).value in graph.entries
    ensures FindEntry(graph, edge.reference).value.slug == edge.target
    ensures NamedBy(FindEntry(graph, edge.reference).value, edge.reference)
  {
    assert IsAuthoredEdge(graph.entries, edge);
  }

  // --- Theorems about queries ------------------------------------------------------------------

  /** An entry is superseded exactly when a resolved obsoletes edge targets it. */
  lemma SupersededIffObsoleted(graph: Graph, reference: string)
    requires FindEntry(graph, reference).Some?
    ensures ForceOf(graph, reference) == Ok(Superseded)
            <==> exists edge :: edge in graph.edges && edge.kind == Obsoletes
                                && edge.target == FindEntry(graph, reference).value.slug
  {
  }

  /** The filters return exactly the matching edges. Their order is the authored order by definition. */
  lemma EdgeFiltersSpec(edges: seq<Edge>, slug: string, kind: Option<EdgeKind>)
    ensures forall e :: e in EdgesFrom(edges, slug, kind) <==> e in edges && e.source == slug && Admits(kind, e.kind)
    ensures forall e :: e in EdgesTo(edges, slug, kind) <==> e in edges && e.target == slug && Admits(kind, e.kind)
  {
    if |edges| > 0 {
      EdgeFiltersSpec(edges[1..], slug, kind);
      assert edges == [edges[0]] + edges[1..];
    }
  }

  lemma PendingFilterSpec(edges: seq<PendingEdge>, slug: string, kind: Option<EdgeKind>)
    ensures forall e :: e in PendingEdgesFrom(edges, slug, kind) <==> e in edges && e.source == slug && Admits(kind, e.kind)
  {
    if |edges| > 0 {
      PendingFilterSpec(edges[1..], slug, kind);
      assert edges == [edges[0]] + edges[1..];
    }
  }

  /** An entry is superseded exactly when [ObsoletedBy] is not empty. */
  lemma SupersededIffObsoletedBy(graph: Graph, reference: string)
    requires FindEntry(graph, reference).Some?
    ensures ObsoletedBy(graph, reference).Ok?
    ensures ForceOf(graph, reference) == Ok(Superseded) <==> ObsoletedBy(graph, reference).value != []
  {
    var slug := FindEntry(graph, reference).value.slug;
    var incoming := EdgesTo(graph.edges, slug, Some(Obsoletes));
    EdgeFiltersSpec(graph.edges, slug, Some(Obsoletes));
    if |incoming| > 0 {
      assert incoming[0] in incoming;
    }
  }

  // --- Walks -----------------------------------------------------------------------------------

  /** [walk] visits its slugs by one or more of [steps]. */
  ghost predicate IsWalk(steps: set<Step>, walk: seq<string>) {
    |walk| >= 2 && forall i | 0 <= i < |walk| - 1 :: Step(walk[i], walk[i + 1]) in steps
  }

  ghost predicate WalkBetween(steps: set<Step>, walk: seq<string>, from: string, to: string) {
    IsWalk(steps, walk) && walk[0] == from && walk[|walk| - 1] == to
  }

  /** One or more of [steps] lead from [from] to [to]. */
  ghost predicate Reaches(steps: set<Step>, from: string, to: string) {
    exists walk :: WalkBetween(steps, walk, from, to)
  }

  /** The entry [slug] obsoletes itself through one or more resolved obsoletes edges. */
  ghost predicate OnObsoletesCycle(graph: Graph, slug: string) {
    Reaches(ObsoletesSteps(graph.edges), slug, slug)
  }

  lemma StepReaches(steps: set<Step>, a: string, b: string)
    requires Step(a, b) in steps
    ensures Reaches(steps, a, b)
  {
    assert WalkBetween(steps, [a, b], a, b);
  }

  lemma ReachesTransitive(steps: set<Step>, a: string, b: string, c: string)
    requires Reaches(steps, a, b) && Reaches(steps, b, c)
    ensures Reaches(steps, a, c)
  {
    var p :| WalkBetween(steps, p, a, b);
    var q :| WalkBetween(steps, q, b, c);
    var walk := p + q[1..];
    forall i | 0 <= i < |walk| - 1 ensures Step(walk[i], walk[i + 1]) in steps {
      if i < |p| - 1 {
        assert walk[i] == p[i] && walk[i + 1] == p[i + 1];
      } else {
        var k := i - (|p| - 1);
        assert walk[i] == q[k] && walk[i + 1] == q[k + 1];
      }
    }
    assert WalkBetween(steps, walk, a, c);
  }

  /** Obsoleted-by steps are obsoletes steps walked backwards. */
  lemma ReachesReversed(edges: seq<Edge>, a: string, b: string)
    ensures Reaches(ObsoletesSteps(edges), a, b) <==> Reaches(ObsoletedBySteps(edges), b, a)
  {
    StepsAreReversed(edges);
    if Reaches(ObsoletesSteps(edges), a, b) {
      ReverseWalk(ObsoletesSteps(edges), ObsoletedBySteps(edges), a, b);
    }
    if Reaches(ObsoletedBySteps(edges), b, a) {
      ReverseWalk(ObsoletedBySteps(edges), ObsoletesSteps(edges), b, a);
    }
  }

  lemma StepsAreReversed(edges: seq<Edge>)
    ensures forall x, y :: Step(x, y) in ObsoletesSteps(edges) <==> Step(y, x) in ObsoletedBySteps(edges)
  {
    forall x, y ensures Step(x, y) in ObsoletesSteps(edges) <==> Step(y, x) in ObsoletedBySteps(edges) {
      if Step(x, y) in ObsoletesSteps(edges) {
        var edge :| edge in edges && edge.kind == Obsoletes && Step(x, y) == Step(edge.source, edge.target);
        assert Step(y, x) == Step(edge.target, edge.source);
      }
      if Step(y, x) in ObsoletedBySteps(edges) {
        var edge :| edge in edges && edge.kind == Obsoletes && Step(y, x) == Step(edge.target, edge.source);
        assert Step(x, y) == Step(edge.source, edge.target);
      }
    }
  }

  lemma ReverseWalk(steps: set<Step>, reversed: set<Step>, a: string, b: string)
    requires forall x, y :: Step(x, y) in steps ==> Step(y, x) in reversed
    requires Reaches(steps, a, b)
    ensures Reaches(reversed, b, a)
  {
    var walk :| WalkBetween(steps, walk, a, b);
    var n := |walk|;
    var back := seq(n, i requires 0 <= i < n => walk[n - 1 - i]);
    forall i | 0 <= i < |back| - 1 ensures Step(back[i], back[i + 1]) in reversed {
      var k := n - 2 - i;
      assert Step(walk[k], walk[k + 1]) in steps;
      assert back[i] == walk[k + 1] && back[i + 1] == walk[k];
    }
    assert WalkBetween(reversed, back, b, a);
  }

  lemma ClosureIsSound(steps: set<Step>, origin: string, frontier: set<string>, seen: set<string>)
    requires forall s | s in frontier + seen :: Reaches(steps, origin, s)
    ensures forall s | s in Closure(steps, frontier, seen) :: Reaches(steps, origin, s)
    decreases Ends(steps) + frontier - seen
  {
    if !(frontier <= seen) {
      var next := Next(steps, frontier - seen);
      forall s | s in next ensures Reaches(steps, origin, s) {
        var step :| step in steps && step.from in frontier - seen && step.to == s;
        assert step == Step(step.from, s);
        StepReaches(steps, step.from, s);
        ReachesTransitive(steps, origin, step.from, s);
      }
      ClosureIsSound(steps, origin, next, seen + frontier);
    }
  }

  lemma ClosureIsClosed(steps: set<Step>, frontier: set<string>, seen: set<string>)
    requires Next(steps, seen) <= seen + frontier
    ensures seen + frontier <= Closure(steps, frontier, seen)
    ensures Next(steps, Closure(steps, frontier, seen)) <= Closure(steps, frontier, seen)
    decreases Ends(steps) + frontier - seen
  {
    if !(frontier <= seen) {
      var next := Next(steps, frontier - seen);
      forall s | s in Next(steps, seen + frontier) ensures s in seen + frontier + next {
        var step :| step in steps && step.from in seen + frontier && step.to == s;
        if step.from in seen {
          assert s in Next(steps, seen);
        }
      }
      ClosureIsClosed(steps, next, seen + frontier);
    }
  }

  /** [ReachableFrom] computes [Reaches]. */
  lemma ReachableIffReaches(steps: set<Step>, a: string, b: string)
    ensures b in ReachableFrom(steps, a) <==> Reaches(steps, a, b)
  {
    var first := Next(steps, {a});
    var all := ReachableFrom(steps, a);
    forall s | s in first ensures Reaches(steps, a, s) {
      var step :| step in steps && step.from in {a} && step.to == s;
      assert step == Step(a, s);
      StepReaches(steps, a, s);
    }
    ClosureIsSound(steps, a, first, {});
    ClosureIsClosed(steps, first, {});
    if Reaches(steps, a, b) {
      var walk :| WalkBetween(steps, walk, a, b);
      var i := 1;
      assert Step(walk[0], walk[1]) in steps;
      while i < |walk| - 1
        invariant 1 <= i < |walk|
        invariant walk[i] in all
      {
        assert Step(walk[i], walk[i + 1]) in steps;
        assert walk[i + 1] in Next(steps, all);
        i := i + 1;
      }
    }
  }

  // --- Theorems about cycles -------------------------------------------------------------------

  ghost predicate IsReported(graph: Graph, slug: string) {
    exists cycle :: cycle in ObsoletesCycles(graph) && cycle.entry == slug
  }

  ghost predicate HasSlug(entries: seq<Entry>, slug: string) {
    exists e :: e in entries && e.slug == slug
  }

  /** The entry [member] obsoletes and is obsoleted by [slug], each through one or more edges. */
  ghost predicate SharesCycle(graph: Graph, slug: string, member: string) {
    && HasSlug(graph.entries, member)
    && Reaches(ObsoletesSteps(graph.edges), slug, member)
    && Reaches(ObsoletesSteps(graph.edges), member, slug)
  }

  lemma SlugsInSpec(entries: seq<Entry>, slugs: set<string>)
    ensures forall s :: s in SlugsIn(entries, slugs) <==> HasSlug(entries, s) && s in slugs
  {
    if |entries| > 0 {
      SlugsInSpec(entries[1..], slugs);
      assert entries == [entries[0]] + entries[1..];
      forall s ensures s in SlugsIn(entries, slugs) <==> HasSlug(entries, s) && s in slugs {
        assert HasSlug(entries, s) <==> s == entries[0].slug || HasSlug(entries[1..], s) by {
          assert entries[0] in entries;
          if HasSlug(entries[1..], s) {
            var e :| e in entries[1..] && e.slug == s;
            assert e in entries;
          }
        }
      }
    }
  }

  lemma CyclesThroughSpec(candidates: seq<Entry>, graph: Graph)
    ensures var cycles := CyclesThrough(candidates, graph.entries, ObsoletesSteps(graph.edges), ObsoletedBySteps(graph.edges));
            && (forall s :: (exists cycle :: cycle in cycles && cycle.entry == s)
                            <==> HasSlug(candidates, s) && OnObsoletesCycle(graph, s))
            && (forall cycle, m | cycle in cycles ::
                  m in cycle.members <==> SharesCycle(graph, cycle.entry, m))
  {
    var forward := ObsoletesSteps(graph.edges);
    var backward := ObsoletedBySteps(graph.edges);
    if |candidates| > 0 {
      var rest := candidates[1..];
      CyclesThroughSpec(rest, graph);
      assert candidates == [candidates[0]] + rest;
      var slug := candidates[0].slug;
      var cycles := CyclesThrough(candidates, graph.entries, forward, backward);
      var others := CyclesThrough(rest, graph.entries, forward, backward);
      ReachableIffReaches(forward, slug, slug);
      var shared := ReachableFrom(forward, slug) * ReachableFrom(backward, slug);
      var head := ObsoletesCycle(slug, SlugsIn(graph.entries, shared));
      assert cycles == if OnObsoletesCycle(graph, slug) then [head] + others else others;
      forall s ensures HasSlug(candidates, s) <==> s == slug || HasSlug(rest, s) {
        assert candidates[0] in candidates;
        if HasSlug(rest, s) {
          var e :| e in rest && e.slug == s;
          assert e in candidates;
        }
      }
      forall s ensures (exists cycle :: cycle in cycles && cycle.entry == s)
                       <==> HasSlug(candidates, s) && OnObsoletesCycle(graph, s) {
        if OnObsoletesCycle(graph, slug) {
          assert head in cycles && head.entry == slug;
        }
        if HasSlug(rest, s) && OnObsoletesCycle(graph, s) {
          var cycle :| cycle in others && cycle.entry == s;
          assert cycle in cycles;
        }
      }
      SlugsInSpec(graph.entries, shared);
      forall m ensures m in head.members <==> SharesCycle(graph, slug, m) {
        ReachableIffReaches(forward, slug, m);
        ReachableIffReaches(backward, slug, m);
        ReachesReversed(graph.edges, m, slug);
      }
      forall cycle, m | cycle in cycles
        ensures m in cycle.members <==> SharesCycle(graph, cycle.entry, m)
      {
        if cycle !in others {
          assert cycle == head;
        }
      }
    }
  }

  /** The check is sound and complete: it reports exactly the entries on an obsoletes cycle. */
  lemma ReportedIffOnCycle(graph: Graph, slug: string)
    ensures IsReported(graph, slug) <==> HasSlug(graph.entries, slug) && OnObsoletesCycle(graph, slug)
  {
    CyclesThroughSpec(graph.entries, graph);
  }

  /** Each report names exactly the entries that lie on a common cycle with the reported one. */
  lemma ReportNamesTheCycle(graph: Graph, cycle: ObsoletesCycle, member: string)
    requires cycle in ObsoletesCycles(graph)
    ensures member in cycle.members <==> SharesCycle(graph, cycle.entry, member)
    ensures cycle.entry in cycle.members
  {
    CyclesThroughSpec(graph.entries, graph);
    assert IsReported(graph, cycle.entry);
    ReportedIffOnCycle(graph, cycle.entry);
    assert OnObsoletesCycle(graph, cycle.entry);
    assert SharesCycle(graph, cycle.entry, cycle.entry);
  }

  /** In a valid graph everything on a cycle is an entry, so nothing on a cycle goes unreported. */
  lemma CycleIsReported(graph: Graph, slug: string)
    requires Valid(graph) && OnObsoletesCycle(graph, slug)
    ensures IsReported(graph, slug)
  {
    var walk :| WalkBetween(ObsoletesSteps(graph.edges), walk, slug, slug);
    assert Step(walk[0], walk[1]) in ObsoletesSteps(graph.edges);
    var edge :| edge in graph.edges && edge.kind == Obsoletes && Step(walk[0], walk[1]) == Step(edge.source, edge.target);
    assert IsAuthoredEdge(graph.entries, edge);
    assert HasSlug(graph.entries, slug);
    ReportedIffOnCycle(graph, slug);
  }

  /** Two entries that obsolete each other are both reported, and each report names both. */
  lemma MutualObsoletesAreReported(graph: Graph, a: string, b: string, cycle: ObsoletesCycle)
    requires Valid(graph)
    requires Step(a, b) in ObsoletesSteps(graph.edges) && Step(b, a) in ObsoletesSteps(graph.edges)
    ensures IsReported(graph, a) && IsReported(graph, b)
    ensures cycle in ObsoletesCycles(graph) && cycle.entry in {a, b} ==> a in cycle.members && b in cycle.members
  {
    var steps := ObsoletesSteps(graph.edges);
    StepReaches(steps, a, b);
    StepReaches(steps, b, a);
    ReachesTransitive(steps, a, b, a);
    ReachesTransitive(steps, b, a, b);
    CycleIsReported(graph, a);
    CycleIsReported(graph, b);
    ReportedIffOnCycle(graph, a);
    ReportedIffOnCycle(graph, b);
    if cycle in ObsoletesCycles(graph) && cycle.entry in {a, b} {
      ReportNamesTheCycle(graph, cycle, a);
      ReportNamesTheCycle(graph, cycle, b);
    }
  }

  /** An entry that obsoletes itself is reported. */
  lemma SelfObsoletesIsReported(graph: Graph, a: string)
    requires Valid(graph) && Step(a, a) in ObsoletesSteps(graph.edges)
    ensures IsReported(graph, a)
  {
    StepReaches(ObsoletesSteps(graph.edges), a, a);
    CycleIsReported(graph, a);
  }

  /** Three entries that obsolete each other in a ring are all reported. */
  lemma RingOfThreeIsReported(graph: Graph, a: string, b: string, c: string)
    requires Valid(graph)
    requires Step(a, b) in ObsoletesSteps(graph.edges)
    requires Step(b, c) in ObsoletesSteps(graph.edges)
    requires Step(c, a) in ObsoletesSteps(graph.edges)
    ensures IsReported(graph, a) && IsReported(graph, b) && IsReported(graph, c)
  {
    var steps := ObsoletesSteps(graph.edges);
    StepReaches(steps, a, b);
    StepReaches(steps, b, c);
    StepReaches(steps, c, a);
    ReachesTransitive(steps, a, b, c);
    ReachesTransitive(steps, b, c, a);
    ReachesTransitive(steps, a, c, a);
    ReachesTransitive(steps, b, a, b);
    ReachesTransitive(steps, c, a, c);
    CycleIsReported(graph, a);
    CycleIsReported(graph, b);
    CycleIsReported(graph, c);
  }

  /** Without obsoletes edges there is nothing to report: updates edges form no cycle. */
  lemma UpdatesAreNotReported(graph: Graph)
    requires forall edge | edge in graph.edges :: edge.kind == Updates
    ensures ObsoletesCycles(graph) == []
  {
    if ObsoletesCycles(graph) != [] {
      var cycle := ObsoletesCycles(graph)[0];
      assert IsReported(graph, cycle.entry);
      ReportedIffOnCycle(graph, cycle.entry);
      var steps := ObsoletesSteps(graph.edges);
      var walk :| WalkBetween(steps, walk, cycle.entry, cycle.entry);
      assert Step(walk[0], walk[1]) in steps;
    }
  }

  // --- Theorems about force and cycles ---------------------------------------------------------

  /** The entry [slug] has the derived force [Superseded]. */
  ghost predicate IsSuperseded(graph: Graph, slug: string) {
    ForceOf(graph, slug) == Ok(Superseded)
  }

  /** An entry is superseded exactly when an obsoleted-by step leaves it. */
  lemma SupersededIffStep(graph: Graph, slug: string)
    requires Valid(graph) && HasSlug(graph.entries, slug)
    ensures IsSuperseded(graph, slug) <==> exists next :: Step(slug, next) in ObsoletedBySteps(graph.edges)
  {
    var entry :| entry in graph.entries && entry.slug == slug;
    assert NamedBy(entry, slug);
    assert FindEntry(graph, slug) == Some(entry);
    if IsSuperseded(graph, slug) {
      var edge :| edge in graph.edges && edge.kind == Obsoletes && edge.target == slug;
      assert Step(slug, edge.source) in ObsoletedBySteps(graph.edges);
    }
  }

  /** An obsoleted-by step ends at an entry. */
  lemma StepEndsAtEntry(graph: Graph, from: string, to: string)
    requires Valid(graph) && Step(from, to) in ObsoletedBySteps(graph.edges)
    ensures HasSlug(graph.entries, from) && HasSlug(graph.entries, to)
  {
    var edge :| edge in graph.edges && edge.kind == Obsoletes && Step(from, to) == Step(edge.target, edge.source);
    assert IsAuthoredEdge(graph.entries, edge);
  }

  /** Every entry on an obsoletes cycle is superseded, whatever its status says. */
  lemma OnCycleIsSuperseded(graph: Graph, slug: string)
    requires Valid(graph) && OnObsoletesCycle(graph, slug)
    ensures IsSuperseded(graph, slug)
  {
    var steps := ObsoletedBySteps(graph.edges);
    ReachesReversed(graph.edges, slug, slug);
    var walk :| WalkBetween(steps, walk, slug, slug);
    assert Step(slug, walk[1]) in steps;
    StepEndsAtEntry(graph, slug, walk[1]);
    SupersededIffStep(graph, slug);
  }

  /**
   * From every superseded entry, obsoleted-by steps lead to an entry that is not superseded or to
   * an entry on an obsoletes cycle. Off a cycle, each step leaves fewer entries reachable, and a
   * register is finite, so following the steps ends.
   */
  lemma SupersededReachesEnd(graph: Graph, slug: string) returns (end: string)
    requires Valid(graph) && HasSlug(graph.entries, slug) && IsSuperseded(graph, slug)
    ensures HasSlug(graph.entries, end)
    ensures Reaches(ObsoletedBySteps(graph.edges), slug, end)
    ensures !IsSuperseded(graph, end) || OnObsoletesCycle(graph, end)
    decreases ReachableFrom(ObsoletedBySteps(graph.edges), slug)
  {
    var steps := ObsoletedBySteps(graph.edges);
    SupersededIffStep(graph, slug);
    var next :| Step(slug, next) in steps;
    StepReaches(steps, slug, next);
    StepEndsAtEntry(graph, slug, next);
    ReachesReversed(graph.edges, next, next);
    if !IsSuperseded(graph, next) || OnObsoletesCycle(graph, next) {
      end := next;
    } else {
      forall s | s in ReachableFrom(steps, next) ensures s in ReachableFrom(steps, slug) {
        ReachableIffReaches(steps, next, s);
        ReachesTransitive(steps, slug, next, s);
        ReachableIffReaches(steps, slug, s);
      }
      ReachableIffReaches(steps, slug, next);
      ReachableIffReaches(steps, next, next);
      assert ReachableFrom(steps, next) < ReachableFrom(steps, slug);
      end := SupersededReachesEnd(graph, next);
      ReachesTransitive(steps, slug, next, end);
    }
  }

  /**
   * The headline: when the check reports no cycle, every superseded entry reaches, by following
   * obsoleted-by steps, an entry that is not superseded.
   */
  lemma SupersededReachesUnsuperseded(graph: Graph, slug: string)
    requires Valid(graph) && ObsoletesCycles(graph) == []
    requires HasSlug(graph.entries, slug) && IsSuperseded(graph, slug)
    ensures exists end :: HasSlug(graph.entries, end)
                          && Reaches(ObsoletedBySteps(graph.edges), slug, end)
                          && !IsSuperseded(graph, end)
  {
    var end := SupersededReachesEnd(graph, slug);
    if OnObsoletesCycle(graph, end) {
      CycleIsReported(graph, end);
    }
  }
}
