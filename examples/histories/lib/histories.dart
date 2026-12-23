/// An undo history for any kind of value.
///
/// The code is generated from `spec/histories.dfy`, where Dafny proves that
/// undo and redo reverse each other and lose nothing.
library;

export 'package:dafny_values/dafny_values.dart' show ValueSeq;
export 'src/histories.g.dart';
