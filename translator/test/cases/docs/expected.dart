// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

/// Reading lists.
///
/// A reading list holds titles and how far their reader got.
library;

/// A page number.
extension type Page._(int _value) implements int {
  /// Creates a [Page] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `1 <= value <= 100000`.
  Page(int value)
    : this._(RangeError.checkValueInInterval(value, 1, 100000, 'value'));
}

/// A title, as printed on the cover.
typedef Title = String;

/// How far a reader got.
sealed class Progress {
  const Progress();
}

/// Not opened yet.
final class Unread extends Progress {
  const Unread();

  @override
  bool operator ==(Object other) => other is Unread;

  @override
  int get hashCode => (Unread).hashCode;

  @override
  String toString() => 'Unread()';
}

/// Opened, and stopped at [page].
final class Started extends Progress {
  const Started(this.page);

  final Page page;

  @override
  bool operator ==(Object other) => other is Started && other.page == page;

  @override
  int get hashCode => Object.hash(Started, page);

  @override
  String toString() => 'Started($page)';
}

/// Read to the end.
final class Finished extends Progress {
  const Finished();

  @override
  bool operator ==(Object other) => other is Finished;

  @override
  int get hashCode => (Finished).hashCode;

  @override
  String toString() => 'Finished()';
}

/// What to do with a title.
enum Verdict {
  /// Keep it on the list.
  keep,

  /// Take it off the list.
  discard,
}

/// One title and how far its reader got.
final class Item {
  const Item(this.title, this.progress);

  /// The title on the cover.
  final Title title;

  /// How far the reader got.
  final Progress progress;

  @override
  bool operator ==(Object other) =>
      other is Item && other.title == title && other.progress == progress;

  @override
  int get hashCode => Object.hash(Item, title, progress);

  @override
  String toString() => 'Item($title, $progress)';
}

/// Whether [item] was read to the end.
///
/// An item that is only [Started] does not count, whatever its page.
/// Use [judge] to decide what to do with it.
bool isDone(Item item) => item.progress is Finished;

/// What to do with [item]: [Verdict.keep] it until it is [Finished].
Verdict judge(Item item) => isDone(item) ? Verdict.discard : Verdict.keep;

Title titleOf(Item item) => item.title;
