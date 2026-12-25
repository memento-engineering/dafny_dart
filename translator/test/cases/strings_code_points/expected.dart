// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
// Strings: code points
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart'
    show ValueMap, ValueSeq, ValueString;

ValueString greeting() => ValueString('hello');

ValueString nothing() => .empty();

ValueString quotes() => ValueString('it\'s "quoted"');

ValueString dollar() => ValueString('cost: \$5 \${total}');

ValueString controls() => ValueString('tab\there\nline\r\u{0}end');

ValueString backslash() => ValueString('C:\\temp');

ValueString escaped() => ValueString('caf\u{E9} \u{1F600}');

ValueString written() => ValueString('na\u{EF}ve \u{2603}');

ValueString verbatim() => ValueString('a "quoted" \\n');

bool isAccepted(ValueString status) => status == ValueString('accepted');

bool differ(ValueString a, ValueString b) => a != b;

ValueString join(ValueString a, ValueString b) => a + ValueString('/') + b;

bool listed(ValueString status, ValueSeq<ValueString> known) =>
    known.contains(status);

/// [names] as a path, each followed by a slash, and then a dot.
ValueString path(ValueSeq<ValueString> names) {
  ValueString acc = .empty();
  while (true) {
    if (names.isEmpty) {
      return acc + ValueString('.');
    }
    acc += names[0] + ValueString('/');
    names = names.sublist(1);
  }
}

/// [names] joined from the last to the first.
ValueString backwards(ValueSeq<ValueString> names) {
  ValueString acc = .empty();
  while (true) {
    if (names.isEmpty) {
      return acc;
    }
    acc = names[0] + acc;
    names = names.sublist(1);
  }
}

ValueString kind(ValueString status) {
  if (status == ValueString('accepted')) {
    return ValueString('binding');
  }
  if (status == ValueString('it\'s')) {
    return ValueString('quoted');
  }
  return ValueString('unknown');
}

typedef Slug = ValueString;

final class const Note(
  final ValueString title,
  final ValueSeq<ValueString> tags,
) {
  @override
  bool operator ==(Object other) =>
      other is Note && other.title == title && other.tags == tags;

  @override
  int get hashCode => Object.hash(Note, title, tags);

  @override
  String toString() => 'Note($title, $tags)';
}

final class const ValueString_(final ValueString text, final bool pinned) {
  @override
  bool operator ==(Object other) =>
      other is ValueString_ && other.text == text && other.pinned == pinned;

  @override
  int get hashCode => Object.hash(ValueString_, text, pinned);

  @override
  String toString() => 'ValueString_($text, $pinned)';
}

ValueString_ pin(ValueString_ item) => ValueString_(item.text, true);

ValueString textOf(ValueString_ item) => switch (item) {
  ValueString_(:final text) => text,
};

Slug slugOf(Note note) => note.title;

ValueString cleared() => .empty();

bool isEmpty(ValueString text) => text == .empty();

ValueString same(ValueString text) => text + ValueString.empty();

Note titled(ValueString title) =>
    Note(title, ValueSeq<ValueString>([title, ValueString.empty()]));

Note blank() => Note(.empty(), .empty());

ValueString entitled(ValueMap<ValueString, Note> titles, ValueString title) =>
    titles.containsKey(title) ? titles[title].title : .empty();

ValueMap<ValueString, ValueString> relabelled() =>
    ValueMap<ValueString, ValueString>({
      ValueString('a'): ValueString('first'),
      ValueString('a'): ValueString('last'),
    });

ValueString last(ValueSeq<ValueString> names, ValueString found) {
  while (true) {
    if (names.isEmpty) {
      return found;
    }
    if (names[0] == .empty()) {
      (names, found) = (names.sublist(1), ValueString.empty());
      continue;
    }
    (names, found) = (names.sublist(1), names[0]);
  }
}
