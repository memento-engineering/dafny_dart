// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

/// Somewhere to go.
sealed class Place {
  const Place();

  /// What people call it.
  String get name;
}

/// A place with a street.
final class Town extends Place {
  const Town(this.name, this.street);

  /// What people call it.
  @override
  final String name;

  /// Its main street.
  final String street;

  @override
  bool operator ==(Object other) =>
      other is Town && other.name == name && other.street == street;

  @override
  int get hashCode => Object.hash(Town, name, street);

  @override
  String toString() => 'Town($name, $street)';
}

/// A place without one.
final class Lake extends Place {
  const Lake(this.name);

  /// The name on the map.
  @override
  final String name;

  @override
  bool operator ==(Object other) => other is Lake && other.name == name;

  @override
  int get hashCode => Object.hash(Lake, name);

  @override
  String toString() => 'Lake($name)';
}

enum Season {
  spring,

  /// The long days.
  summer,
  winter,
}

final class Visit {
  const Visit(this.place, this.season);

  final Place place;

  /// When it happened.
  ///
  /// Never [Season.winter].
  final Season season;

  @override
  bool operator ==(Object other) =>
      other is Visit && other.place == place && other.season == season;

  @override
  int get hashCode => Object.hash(Visit, place, season);

  @override
  String toString() => 'Visit($place, $season)';
}

/// The name of [place]: a [Town] or a [Lake].
String nameOf(Place place) => place.name;

/// What to write about [visit]. It uses [_suffix].
String describe(Visit visit) => nameOf(visit.place) + _suffix(visit.season);

/// What [season] adds.
String _suffix(Season season) => switch (season) {
  Season.summer => ', in the sun',
  _ => '',
};
