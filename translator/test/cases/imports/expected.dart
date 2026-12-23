// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

typedef Name = String;

enum Color { red, green }

bool same(Color left, Color right) => left == right && left == Color.red;

Name nameOf(Color color) => switch (color) {
  Color.red => 'red',
  Color.green => 'green',
};
