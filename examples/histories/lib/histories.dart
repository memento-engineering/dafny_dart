/// An undo history for any kind of value.
///
/// The code is generated from `spec/histories.dfy`, where Dafny proves that
/// undo and redo reverse each other and lose nothing.
library;

export 'src/histories.g.dart';
