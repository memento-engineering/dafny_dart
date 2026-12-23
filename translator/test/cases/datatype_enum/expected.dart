// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

/// The colours of a traffic light.
enum Light { red, amber, green }

/// What a driver does at a light.
enum Action { stop, default_, continue_ }

/// The colour that follows [light].
Light next(Light light) => switch (light) {
  .red => .green,
  .amber => .red,
  .green => .amber,
};

/// What to do at [light].
Action actionAt(Light light) => switch (light) {
  .green => .continue_,
  _ => .stop,
};

bool mayGo(Light light) => light == .green;

bool mustWait(Light light) => light != .green;

bool isRed(Light light) => light == .red;

Action fallback() => .default_;
