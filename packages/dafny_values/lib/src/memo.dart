/// The cell in which a value keeps something it computed. Not exported.
library;

/// Holds a result that is computed on first use and then kept.
///
/// A cell belongs to one value and no other value refers to it. It is written
/// on first use only, with a result that follows from the contents of its
/// value alone, so writing it changes nothing a caller can observe. It is not a
/// stored position of `stores.dart`, and the invariant there does not speak of
/// it.
final class Memo<T extends Object> {
  /// Creates a cell that holds no result yet.
  Memo();

  /// The result, or null as long as nothing asked for it.
  ///
  /// It is written on first use only. It is not a stored position of
  /// `stores.dart`.
  T? value;
}
