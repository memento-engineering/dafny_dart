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
export 'src/decision_graph.g.dart';
