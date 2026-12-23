// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: DecisionGraph.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

/// The citation graph of one decision register.
///
/// Entries cite each other by slug or by legacy id. This module resolves the citations, derives
/// which entries are still in force, and finds the entries that obsolete themselves through a cycle.
///
/// Reading files and parsing text happen outside: a status and every reference arrive here already
/// classified. Failures are values ([Result]), never exceptions.
///
/// The file has two parts. Everything before "Specification" is compiled. Everything after it is
/// ghost: definitions and theorems that the verifier checks and the compiler erases.
library;

import 'package:dafny_values/dafny_values.dart';

/// A value that may be absent.
sealed class Option<T> {
  const Option();
}

/// No value.
final class None<T> extends Option<T> {
  const None();

  @override
  bool operator ==(Object other) => other is None<Object?>;

  @override
  int get hashCode => (None).hashCode;

  @override
  String toString() => 'None()';
}

/// The value [value].
final class Some<T> extends Option<T> {
  const Some(this.value);

  final T value;

  @override
  bool operator ==(Object other) =>
      other is Some<Object?> && other.value == value;

  @override
  int get hashCode => Object.hash(Some, value);

  @override
  String toString() => 'Some($value)';
}

/// The outcome of an operation that can fail.
sealed class Result<T> {
  const Result();
}

/// The operation succeeded with [value].
final class Ok<T> extends Result<T> {
  const Ok(this.value);

  final T value;

  @override
  bool operator ==(Object other) =>
      other is Ok<Object?> && other.value == value;

  @override
  int get hashCode => Object.hash(Ok, value);

  @override
  String toString() => 'Ok($value)';
}

/// The operation failed because of [error].
final class Err<T> extends Result<T> {
  const Err(this.error);

  final GraphError error;

  @override
  bool operator ==(Object other) =>
      other is Err<Object?> && other.error == error;

  @override
  int get hashCode => Object.hash(Err, error);

  @override
  String toString() => 'Err($error)';
}

/// Why a graph could not be built, or why a query has no answer.
sealed class GraphError {
  const GraphError();
}

/// The entries [first] and [second] both have the slug [slug].
final class DuplicateSlug extends GraphError {
  const DuplicateSlug(this.slug, this.first, this.second);

  final String slug;

  final Entry first;

  final Entry second;

  @override
  bool operator ==(Object other) =>
      other is DuplicateSlug &&
      other.slug == slug &&
      other.first == first &&
      other.second == second;

  @override
  int get hashCode => Object.hash(DuplicateSlug, slug, first, second);

  @override
  String toString() => 'DuplicateSlug($slug, $first, $second)';
}

/// The legacy id [reference] of [second] already names [first]. The two are the same entry
/// when an entry's legacy id repeats its own slug.
final class DuplicateReference extends GraphError {
  const DuplicateReference(this.reference, this.first, this.second);

  final String reference;

  final Entry first;

  final Entry second;

  @override
  bool operator ==(Object other) =>
      other is DuplicateReference &&
      other.reference == reference &&
      other.first == first &&
      other.second == second;

  @override
  int get hashCode => Object.hash(DuplicateReference, reference, first, second);

  @override
  String toString() => 'DuplicateReference($reference, $first, $second)';
}

/// The entry [source] cites [reference], which names no entry of the register.
final class UnresolvedReference extends GraphError {
  const UnresolvedReference(this.source, this.reference);

  final String source;

  final String reference;

  @override
  bool operator ==(Object other) =>
      other is UnresolvedReference &&
      other.source == source &&
      other.reference == reference;

  @override
  int get hashCode => Object.hash(UnresolvedReference, source, reference);

  @override
  String toString() => 'UnresolvedReference($source, $reference)';
}

/// A query asked for [reference], which names no entry of the register.
final class UnknownReference extends GraphError {
  const UnknownReference(this.reference);

  final String reference;

  @override
  bool operator ==(Object other) =>
      other is UnknownReference && other.reference == reference;

  @override
  int get hashCode => Object.hash(UnknownReference, reference);

  @override
  String toString() => 'UnknownReference($reference)';
}

/// The status text [status] says nothing about force.
final class UnsupportedStatus extends GraphError {
  const UnsupportedStatus(this.status);

  final String status;

  @override
  bool operator ==(Object other) =>
      other is UnsupportedStatus && other.status == status;

  @override
  int get hashCode => Object.hash(UnsupportedStatus, status);

  @override
  String toString() => 'UnsupportedStatus($status)';
}

/// The status an entry declares, already parsed.
sealed class Status {
  const Status();
}

/// `accepted`
final class StatusAccepted extends Status {
  const StatusAccepted();

  @override
  bool operator ==(Object other) => other is StatusAccepted;

  @override
  int get hashCode => (StatusAccepted).hashCode;

  @override
  String toString() => 'StatusAccepted()';
}

/// `deprecated`
final class StatusDeprecated extends Status {
  const StatusDeprecated();

  @override
  bool operator ==(Object other) => other is StatusDeprecated;

  @override
  int get hashCode => (StatusDeprecated).hashCode;

  @override
  String toString() => 'StatusDeprecated()';
}

/// `rejected`
final class StatusRejected extends Status {
  const StatusRejected();

  @override
  bool operator ==(Object other) => other is StatusRejected;

  @override
  int get hashCode => (StatusRejected).hashCode;

  @override
  String toString() => 'StatusRejected()';
}

/// `superseded by ...`: a cached value that does not remove force by itself.
final class StatusSuperseded extends Status {
  const StatusSuperseded();

  @override
  bool operator ==(Object other) => other is StatusSuperseded;

  @override
  int get hashCode => (StatusSuperseded).hashCode;

  @override
  String toString() => 'StatusSuperseded()';
}

/// Any other text, kept as written in [text].
final class StatusUnsupported extends Status {
  const StatusUnsupported(this.text);

  final String text;

  @override
  bool operator ==(Object other) =>
      other is StatusUnsupported && other.text == text;

  @override
  int get hashCode => Object.hash(StatusUnsupported, text);

  @override
  String toString() => 'StatusUnsupported($text)';
}

/// A citation as written in an entry.
sealed class Reference {
  const Reference();

  String get text;
}

/// A slug or legacy id of this register.
final class LocalReference extends Reference {
  const LocalReference(this.text);

  @override
  final String text;

  @override
  bool operator ==(Object other) =>
      other is LocalReference && other.text == text;

  @override
  int get hashCode => Object.hash(LocalReference, text);

  @override
  String toString() => 'LocalReference($text)';
}

/// An entry of another register: the text contains `#`.
final class CrossRegisterReference extends Reference {
  const CrossRegisterReference(this.text);

  @override
  final String text;

  @override
  bool operator ==(Object other) =>
      other is CrossRegisterReference && other.text == text;

  @override
  int get hashCode => Object.hash(CrossRegisterReference, text);

  @override
  String toString() => 'CrossRegisterReference($text)';
}

/// One entry of the register: the part of it that the graph reads.
final class Entry {
  const Entry(
    this.slug,
    this.file,
    this.legacyId,
    this.status,
    this.obsoletes,
    this.updates,
  );

  /// The entry's identity, unique within its register.
  final String slug;

  /// The file the entry came from. It is carried for error messages and never compared.
  final String file;

  /// An identifier kept from an older register, which also names the entry.
  final Option<String> legacyId;

  /// The declared status.
  final Status status;

  /// The entries this one replaces entirely.
  final ValueSeq<Reference> obsoletes;

  /// The entries this one amends, which remain in force.
  final ValueSeq<Reference> updates;

  @override
  bool operator ==(Object other) =>
      other is Entry &&
      other.slug == slug &&
      other.file == file &&
      other.legacyId == legacyId &&
      other.status == status &&
      other.obsoletes == obsoletes &&
      other.updates == updates;

  @override
  int get hashCode =>
      Object.hash(Entry, slug, file, legacyId, status, obsoletes, updates);

  @override
  String toString() =>
      'Entry($slug, $file, $legacyId, $status, $obsoletes, $updates)';
}

/// The two authored relations between entries.
enum EdgeKind {
  /// The source entirely replaces the target.
  obsoletes,

  /// The source amends a target that remains in force.
  updates,
}

/// An authored citation whose target is an entry of this register.
final class Edge {
  const Edge(this.source, this.target, this.reference, this.kind);

  /// The slug of the entry that authored the edge.
  final String source;

  /// The slug of the entry the edge resolves to.
  final String target;

  /// The target as the source wrote it: a slug or a legacy id.
  final String reference;

  /// Whether the source obsoletes or updates the target.
  final EdgeKind kind;

  @override
  bool operator ==(Object other) =>
      other is Edge &&
      other.source == source &&
      other.target == target &&
      other.reference == reference &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(Edge, source, target, reference, kind);

  @override
  String toString() => 'Edge($source, $target, $reference, $kind)';
}

/// Why an authored citation is pending.
enum PendingReason {
  /// It cites another register.
  crossRegister,

  /// It is local, and no entry has that slug or legacy id.
  unresolved,
}

/// An authored citation without a target in this register.
final class PendingEdge {
  const PendingEdge(this.source, this.reference, this.kind, this.reason);

  /// The slug of the entry that authored the edge.
  final String source;

  /// The target as the source wrote it.
  final String reference;

  /// Whether the source obsoletes or updates the target.
  final EdgeKind kind;

  /// Why the edge is pending.
  final PendingReason reason;

  @override
  bool operator ==(Object other) =>
      other is PendingEdge &&
      other.source == source &&
      other.reference == reference &&
      other.kind == kind &&
      other.reason == reason;

  @override
  int get hashCode => Object.hash(PendingEdge, source, reference, kind, reason);

  @override
  String toString() => 'PendingEdge($source, $reference, $kind, $reason)';
}

/// What [buildGraph] does with a local reference that names no entry.
enum UnresolvedMode {
  /// Fail on the first one.
  failOnUnresolved,

  /// Keep each one as a pending edge with the reason [PendingReason.unresolved].
  keepUnresolved,
}

/// The force of an entry, derived from the graph.
enum Force {
  /// The entry remains in force.
  binding,

  /// A resolved obsoletes edge replaces the entry.
  superseded,

  /// The entry is deprecated.
  vacated,

  /// The entry is rejected.
  rejected,
}

/// A register with its citations resolved. Build one with [buildGraph].
final class Graph {
  const Graph(this.entries, this.references, this.edges, this.pendingEdges);

  /// The entries, in register order.
  final ValueSeq<Entry> entries;

  /// The entry that each slug and each legacy id names.
  final ValueMap<String, Entry> references;

  /// The resolved edges, in authored order.
  final ValueSeq<Edge> edges;

  /// The pending edges, in authored order.
  final ValueSeq<PendingEdge> pendingEdges;

  @override
  bool operator ==(Object other) =>
      other is Graph &&
      other.entries == entries &&
      other.references == references &&
      other.edges == edges &&
      other.pendingEdges == pendingEdges;

  @override
  int get hashCode =>
      Object.hash(Graph, entries, references, edges, pendingEdges);

  @override
  String toString() => 'Graph($entries, $references, $edges, $pendingEdges)';
}

/// An entry that obsoletes itself, directly or through other entries.
final class ObsoletesCycle {
  const ObsoletesCycle(this.entry, this.members);

  /// The slug of the entry.
  final String entry;

  /// The slugs of all entries that share a cycle with [entry], in register order. [entry] is one
  /// of them.
  final ValueSeq<String> members;

  @override
  bool operator ==(Object other) =>
      other is ObsoletesCycle &&
      other.entry == entry &&
      other.members == members;

  @override
  int get hashCode => Object.hash(ObsoletesCycle, entry, members);

  @override
  String toString() => 'ObsoletesCycle($entry, $members)';
}

/// One citation before resolution.
final class AuthoredEdge {
  const AuthoredEdge(this.source, this.reference, this.kind);

  /// The slug of the entry that authored the edge.
  final String source;

  /// The target as parsed.
  final Reference reference;

  /// Whether the source obsoletes or updates the target.
  final EdgeKind kind;

  @override
  bool operator ==(Object other) =>
      other is AuthoredEdge &&
      other.source == source &&
      other.reference == reference &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(AuthoredEdge, source, reference, kind);

  @override
  String toString() => 'AuthoredEdge($source, $reference, $kind)';
}

/// One step from an entry to another, both given by slug.
final class Step {
  const Step(this.from, this.to);

  /// Where the step starts.
  final String from;

  /// Where the step ends.
  final String to;

  @override
  bool operator ==(Object other) =>
      other is Step && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(Step, from, to);

  @override
  String toString() => 'Step($from, $to)';
}

/// Resolves the citations of [entries].
///
/// Duplicate slugs are checked first, then legacy ids that name a second entry, then unresolved
/// local references, which fail only under [UnresolvedMode.failOnUnresolved]. Each check reports the first
/// offence in register order. An entry's obsoletes references come before its updates references.
Result<Graph> buildGraph(ValueSeq<Entry> entries, UnresolvedMode mode) {
  switch (indexSlugs(entries, ValueMap<String, Entry>.empty())) {
    case Err(:final error):
      return Err<Graph>(error);
    case Ok(value: final bySlug):
      switch (indexLegacyIds(entries, bySlug)) {
        case Err(:final error):
          return Err<Graph>(error);
        case Ok(value: final references):
          final ValueSeq<AuthoredEdge> authored = authoredEdges(entries);
          return switch (firstUnresolved(authored, references, mode)) {
            Some(value: final edge) => Err<Graph>(
              UnresolvedReference(edge.source, edge.reference.text),
            ),
            None() => Ok<Graph>(
              Graph(
                entries,
                references,
                resolvedEdges(authored, references),
                pendingEdges(authored, references),
              ),
            ),
          };
      }
  }
}

/// Adds the slug of each of [entries] to [index], failing on the first slug already there.
Result<ValueMap<String, Entry>> indexSlugs(
  ValueSeq<Entry> entries,
  ValueMap<String, Entry> index,
) {
  if (entries.isEmpty) {
    return Ok<ValueMap<String, Entry>>(index);
  }
  final Entry entry = entries[0];
  if (index.containsKey(entry.slug)) {
    return Err<ValueMap<String, Entry>>(
      DuplicateSlug(entry.slug, index[entry.slug], entry),
    );
  }
  return indexSlugs(entries.sublist(1), index.withEntry(entry.slug, entry));
}

/// Adds the legacy id of each of [entries] to [index], failing on the first one already there.
Result<ValueMap<String, Entry>> indexLegacyIds(
  ValueSeq<Entry> entries,
  ValueMap<String, Entry> index,
) {
  if (entries.isEmpty) {
    return Ok<ValueMap<String, Entry>>(index);
  }
  final Entry entry = entries[0];
  return switch (entry.legacyId) {
    None() => indexLegacyIds(entries.sublist(1), index),
    Some(value: final id) =>
      index.containsKey(id)
          ? Err<ValueMap<String, Entry>>(
              DuplicateReference(id, index[id], entry),
            )
          : indexLegacyIds(entries.sublist(1), index.withEntry(id, entry)),
  };
}

/// Every citation of [entries], entry by entry, obsoletes before updates.
ValueSeq<AuthoredEdge> authoredEdges(ValueSeq<Entry> entries) {
  if (entries.isEmpty) {
    return ValueSeq<AuthoredEdge>.empty();
  }
  final Entry entry = entries[0];
  return authoredFrom(entry.slug, entry.obsoletes, EdgeKind.obsoletes) +
      authoredFrom(entry.slug, entry.updates, EdgeKind.updates) +
      authoredEdges(entries.sublist(1));
}

/// The citations of one entry and one kind, in the order written.
ValueSeq<AuthoredEdge> authoredFrom(
  String source,
  ValueSeq<Reference> references,
  EdgeKind kind,
) => references.isEmpty
    ? ValueSeq<AuthoredEdge>.empty()
    : ValueSeq<AuthoredEdge>([AuthoredEdge(source, references[0], kind)]) +
          authoredFrom(source, references.sublist(1), kind);

/// Whether [reference] is local and absent from [index].
bool isUnresolved(Reference reference, ValueMap<String, Entry> index) =>
    switch (reference) {
      CrossRegisterReference() => false,
      LocalReference(:final text) => !index.containsKey(text),
    };

/// The first unresolved citation when [mode] forbids them, and none otherwise.
Option<AuthoredEdge> firstUnresolved(
  ValueSeq<AuthoredEdge> authored,
  ValueMap<String, Entry> index,
  UnresolvedMode mode,
) {
  if (mode == UnresolvedMode.keepUnresolved || authored.isEmpty) {
    return const None<AuthoredEdge>();
  }
  if (isUnresolved(authored[0].reference, index)) {
    return Some<AuthoredEdge>(authored[0]);
  }
  return firstUnresolved(authored.sublist(1), index, mode);
}

/// The citations that resolve through [index], in order.
ValueSeq<Edge> resolvedEdges(
  ValueSeq<AuthoredEdge> authored,
  ValueMap<String, Entry> index,
) => authored.isEmpty
    ? ValueSeq<Edge>.empty()
    : resolvedEdge(authored[0], index) +
          resolvedEdges(authored.sublist(1), index);

/// The edge that [authored] resolves to, or nothing.
ValueSeq<Edge> resolvedEdge(
  AuthoredEdge authored,
  ValueMap<String, Entry> index,
) => switch (authored.reference) {
  CrossRegisterReference() => ValueSeq<Edge>.empty(),
  LocalReference(:final text) =>
    index.containsKey(text)
        ? ValueSeq<Edge>([
            Edge(authored.source, index[text].slug, text, authored.kind),
          ])
        : ValueSeq<Edge>.empty(),
};

/// The citations that do not resolve through [index], in order.
ValueSeq<PendingEdge> pendingEdges(
  ValueSeq<AuthoredEdge> authored,
  ValueMap<String, Entry> index,
) => authored.isEmpty
    ? ValueSeq<PendingEdge>.empty()
    : pendingFor(authored[0], index) + pendingEdges(authored.sublist(1), index);

/// The pending edge that [authored] leaves, or nothing.
ValueSeq<PendingEdge> pendingFor(
  AuthoredEdge authored,
  ValueMap<String, Entry> index,
) => switch (authored.reference) {
  CrossRegisterReference(:final text) => ValueSeq<PendingEdge>([
    PendingEdge(
      authored.source,
      text,
      authored.kind,
      PendingReason.crossRegister,
    ),
  ]),
  LocalReference(:final text) =>
    index.containsKey(text)
        ? ValueSeq<PendingEdge>.empty()
        : ValueSeq<PendingEdge>([
            PendingEdge(
              authored.source,
              text,
              authored.kind,
              PendingReason.unresolved,
            ),
          ]),
};

/// The entry that the slug or legacy id [reference] names, if there is one.
Option<Entry> findEntry(Graph graph, String reference) =>
    graph.references.containsKey(reference)
    ? Some<Entry>(graph.references[reference])
    : const None<Entry>();

/// The entry that [reference] names, or [UnknownReference].
Result<Entry> entryOf(Graph graph, String reference) =>
    switch (findEntry(graph, reference)) {
      Some(value: final entry) => Ok<Entry>(entry),
      None() => Err<Entry>(UnknownReference(reference)),
    };

/// The resolved edges that [reference] authored, of [kind] or of both kinds.
Result<ValueSeq<Edge>> outgoingFrom(
  Graph graph,
  String reference,
  Option<EdgeKind> kind,
) => switch (entryOf(graph, reference)) {
  Err(:final error) => Err<ValueSeq<Edge>>(error),
  Ok(value: final entry) => Ok<ValueSeq<Edge>>(
    edgesFrom(graph.edges, entry.slug, kind),
  ),
};

/// The resolved edges that target [reference], of [kind] or of both kinds.
Result<ValueSeq<Edge>> incomingTo(
  Graph graph,
  String reference,
  Option<EdgeKind> kind,
) => switch (entryOf(graph, reference)) {
  Err(:final error) => Err<ValueSeq<Edge>>(error),
  Ok(value: final entry) => Ok<ValueSeq<Edge>>(
    edgesTo(graph.edges, entry.slug, kind),
  ),
};

/// The pending edges that [reference] authored, of [kind] or of both kinds.
Result<ValueSeq<PendingEdge>> pendingFrom(
  Graph graph,
  String reference,
  Option<EdgeKind> kind,
) => switch (entryOf(graph, reference)) {
  Err(:final error) => Err<ValueSeq<PendingEdge>>(error),
  Ok(value: final entry) => Ok<ValueSeq<PendingEdge>>(
    pendingEdgesFrom(graph.pendingEdges, entry.slug, kind),
  ),
};

/// The slugs of the entries that entirely replace [reference], one for each edge.
Result<ValueSeq<String>> obsoletedBy(Graph graph, String reference) =>
    switch (incomingTo(graph, reference, Some<EdgeKind>(EdgeKind.obsoletes))) {
      Err(:final error) => Err<ValueSeq<String>>(error),
      Ok(value: final edges) => Ok<ValueSeq<String>>(sources(edges)),
    };

/// The slugs of the entries that amend [reference], one for each edge.
Result<ValueSeq<String>> updatedBy(Graph graph, String reference) =>
    switch (incomingTo(graph, reference, Some<EdgeKind>(EdgeKind.updates))) {
      Err(:final error) => Err<ValueSeq<String>>(error),
      Ok(value: final edges) => Ok<ValueSeq<String>>(sources(edges)),
    };

/// The force of [reference].
///
/// A resolved obsoletes edge wins over the declared status. A `superseded by ...` status without
/// such an edge is stale, so the entry still binds.
Result<Force> forceOf(Graph graph, String reference) {
  switch (entryOf(graph, reference)) {
    case Err(:final error):
      return Err<Force>(error);
    case Ok(value: final entry):
      if (isObsoleted(graph.edges, entry.slug)) {
        return Ok<Force>(Force.superseded);
      }
      return switch (entry.status) {
        StatusAccepted() => Ok<Force>(Force.binding),
        StatusSuperseded() => Ok<Force>(Force.binding),
        StatusDeprecated() => Ok<Force>(Force.vacated),
        StatusRejected() => Ok<Force>(Force.rejected),
        StatusUnsupported(:final text) => Err<Force>(UnsupportedStatus(text)),
      };
  }
}

/// Whether [reference] remains in force. It fails when [forceOf] fails.
Result<bool> isBinding(Graph graph, String reference) =>
    switch (forceOf(graph, reference)) {
      Err(:final error) => Err<bool>(error),
      Ok(value: final force) => Ok<bool>(force == Force.binding),
    };

/// Whether one of [edges] obsoletes the entry [slug].
bool isObsoleted(ValueSeq<Edge> edges, String slug) =>
    edges.any((edge) => edge.kind == EdgeKind.obsoletes && edge.target == slug);

/// Whether the filter [wanted] admits [kind]. No filter admits both kinds.
bool admits(Option<EdgeKind> wanted, EdgeKind kind) => switch (wanted) {
  None() => true,
  Some(value: final only) => only == kind,
};

/// The [edges] with the source [slug] that [kind] admits, in order.
ValueSeq<Edge> edgesFrom(
  ValueSeq<Edge> edges,
  String slug,
  Option<EdgeKind> kind,
) {
  if (edges.isEmpty) {
    return ValueSeq<Edge>.empty();
  }
  if (edges[0].source == slug && admits(kind, edges[0].kind)) {
    return ValueSeq<Edge>([edges[0]]) + edgesFrom(edges.sublist(1), slug, kind);
  }
  return edgesFrom(edges.sublist(1), slug, kind);
}

/// The [edges] with the target [slug] that [kind] admits, in order.
ValueSeq<Edge> edgesTo(
  ValueSeq<Edge> edges,
  String slug,
  Option<EdgeKind> kind,
) {
  if (edges.isEmpty) {
    return ValueSeq<Edge>.empty();
  }
  if (edges[0].target == slug && admits(kind, edges[0].kind)) {
    return ValueSeq<Edge>([edges[0]]) + edgesTo(edges.sublist(1), slug, kind);
  }
  return edgesTo(edges.sublist(1), slug, kind);
}

/// The pending [edges] with the source [slug] that [kind] admits, in order.
ValueSeq<PendingEdge> pendingEdgesFrom(
  ValueSeq<PendingEdge> edges,
  String slug,
  Option<EdgeKind> kind,
) {
  if (edges.isEmpty) {
    return ValueSeq<PendingEdge>.empty();
  }
  if (edges[0].source == slug && admits(kind, edges[0].kind)) {
    return ValueSeq<PendingEdge>([edges[0]]) +
        pendingEdgesFrom(edges.sublist(1), slug, kind);
  }
  return pendingEdgesFrom(edges.sublist(1), slug, kind);
}

/// The source of each of [edges], in order.
ValueSeq<String> sources(ValueSeq<Edge> edges) => edges.isEmpty
    ? ValueSeq<String>.empty()
    : ValueSeq<String>([edges[0].source]) + sources(edges.sublist(1));

/// Every entry that lies on a cycle of resolved obsoletes edges, in register order.
///
/// An entry that is superseded by an entry on a cycle, but does not lie on one, is not listed.
/// Updates edges and pending edges never form a cycle.
ValueSeq<ObsoletesCycle> obsoletesCycles(Graph graph) => cyclesThrough(
  graph.entries,
  graph.entries,
  obsoletesSteps(graph.edges),
  obsoletedBySteps(graph.edges),
);

/// The cycles through each of [candidates]. [forward] holds the obsoletes steps, [backward] the
/// same steps reversed, and [entries] is the whole register.
ValueSeq<ObsoletesCycle> cyclesThrough(
  ValueSeq<Entry> candidates,
  ValueSeq<Entry> entries,
  ValueSet<Step> forward,
  ValueSet<Step> backward,
) {
  if (candidates.isEmpty) {
    return ValueSeq<ObsoletesCycle>.empty();
  }
  final String slug = candidates[0].slug;
  final ValueSet<String> after = reachableFrom(forward, slug);
  final ValueSeq<ObsoletesCycle> rest = cyclesThrough(
    candidates.sublist(1),
    entries,
    forward,
    backward,
  );
  if (after.contains(slug)) {
    return ValueSeq<ObsoletesCycle>([
          ObsoletesCycle(
            slug,
            slugsIn(entries, after.intersection(reachableFrom(backward, slug))),
          ),
        ]) +
        rest;
  }
  return rest;
}

/// The steps from each obsoleting entry to the entry it obsoletes.
ValueSet<Step> obsoletesSteps(ValueSeq<Edge> edges) => ValueSet<Step>([
  for (final edge in edges)
    if (edge.kind == EdgeKind.obsoletes) Step(edge.source, edge.target),
]);

/// The steps from each obsoleted entry to the entry that obsoletes it.
ValueSet<Step> obsoletedBySteps(ValueSeq<Edge> edges) => ValueSet<Step>([
  for (final edge in edges)
    if (edge.kind == EdgeKind.obsoletes) Step(edge.target, edge.source),
]);

/// Every slug that one or more of [steps] lead to from [slug].
ValueSet<String> reachableFrom(ValueSet<Step> steps, String slug) => closure(
  steps,
  next(steps, ValueSet<String>([slug])),
  ValueSet<String>.empty(),
);

/// Every slug that one of [steps] leads to from a member of [slugs].
ValueSet<String> next(ValueSet<Step> steps, ValueSet<String> slugs) =>
    ValueSet<String>([
      for (final step in steps)
        if (slugs.contains(step.from)) step.to,
    ]);

/// [seen], [frontier], and everything that [steps] lead to from [frontier], one level at a time.
ValueSet<String> closure(
  ValueSet<Step> steps,
  ValueSet<String> frontier,
  ValueSet<String> seen,
) => frontier.isSubsetOf(seen)
    ? seen
    : closure(
        steps,
        next(steps, frontier.difference(seen)),
        seen.union(frontier),
      );

/// The slugs of those [entries] whose slug is in [slugs], in register order.
ValueSeq<String> slugsIn(ValueSeq<Entry> entries, ValueSet<String> slugs) {
  if (entries.isEmpty) {
    return ValueSeq<String>.empty();
  }
  if (slugs.contains(entries[0].slug)) {
    return ValueSeq<String>([entries[0].slug]) +
        slugsIn(entries.sublist(1), slugs);
  }
  return slugsIn(entries.sublist(1), slugs);
}
