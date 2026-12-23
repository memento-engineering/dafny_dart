/// The citation graph of a decision register: which entries are in force, and which obsolete each
/// other in a cycle.
///
/// Everything here is generated from `spec/DecisionGraph.dfy`, where it is proved. Start with
/// [buildGraph], then ask [forceOf], [outgoingFrom], [incomingTo] or [obsoletesCycles].
///
/// The collections in the signatures are immutable values from `package:dafny_values`, which this
/// library exports too.
library;

import 'src/decision_graph.g.dart';

export 'package:dafny_values/dafny_values.dart'
    show ValueMap, ValueSeq, ValueSet;

// The functions that the proof is built from are left out: they are total, but no caller needs them.
export 'src/decision_graph.g.dart'
    show
        CrossRegisterReference,
        DuplicateReference,
        DuplicateSlug,
        Edge,
        EdgeKind,
        Entry,
        Err,
        Force,
        Graph,
        GraphError,
        LocalReference,
        None,
        ObsoletesCycle,
        Ok,
        Option,
        PendingEdge,
        PendingReason,
        Reference,
        Result,
        Some,
        Status,
        StatusAccepted,
        StatusDeprecated,
        StatusRejected,
        StatusSuperseded,
        StatusUnsupported,
        UnknownReference,
        UnresolvedMode,
        UnresolvedReference,
        UnsupportedStatus,
        buildGraph,
        entryOf,
        findEntry,
        forceOf,
        incomingTo,
        isBinding,
        obsoletedBy,
        obsoletesCycles,
        outgoingFrom,
        pendingFrom,
        updatedBy;
