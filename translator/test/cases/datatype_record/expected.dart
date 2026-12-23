// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

/// A named thing that may be pinned.
final class Label {
  const Label(this.name, this.pinned);

  final String name;

  final bool pinned;

  @override
  bool operator ==(Object other) =>
      other is Label && other.name == name && other.pinned == pinned;

  @override
  int get hashCode => Object.hash(Label, name, pinned);

  @override
  String toString() => 'Label($name, $pinned)';
}

/// A link between two labels.
final class Link {
  const Link(this.from, this.to);

  final Label from;

  final Label to;

  @override
  bool operator ==(Object other) =>
      other is Link && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(Link, from, to);

  @override
  String toString() => 'Link($from, $to)';
}

Label pin(Label item) => Label(item.name, true);

Link reverse(Link link) => Link(link.to, link.from);

bool isLoop(Link link) => link.from == link.to;

String sourceName(Link link) => switch (link) {
  Link(from: Label(:final name)) => name,
};

bool isLabel(Label item) => true;
