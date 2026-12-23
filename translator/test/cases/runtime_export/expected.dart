// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueMap, ValueSeq;

typedef Tags = ValueSeq<String>;

final class const Entry(final String slug, final Tags tags) {
  @override
  bool operator ==(Object other) =>
      other is Entry && other.slug == slug && other.tags == tags;

  @override
  int get hashCode => Object.hash(Entry, slug, tags);

  @override
  String toString() => 'Entry($slug, $tags)';
}

ValueMap<String, Entry> single(Entry entry) =>
    ValueMap<String, Entry>({entry.slug: entry});

bool isTagged(Entry entry, String tag) => entry.tags.contains(tag);

ValueSet<String> _slugs(ValueSeq<Entry> entries) =>
    ValueSet<String>([for (final entry in entries) entry.slug]);

bool distinct(ValueSeq<Entry> entries) =>
    _slugs(entries).length == entries.length;
