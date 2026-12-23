// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

final class Pair {
  const Pair(this.this_, this.other);

  final String this_;

  final String other;

  @override
  bool operator ==(Object other) =>
      other is Pair && other.this_ == this_ && other.other == this.other;

  @override
  int get hashCode => Object.hash(Pair, this_, other);

  @override
  String toString() => 'Pair($this_, $other)';
}

final class Digest {
  const Digest(this.hashCode_, this.toString_, this.get);

  final String hashCode_;

  final String toString_;

  final String get;

  @override
  bool operator ==(Object other) =>
      other is Digest &&
      other.hashCode_ == hashCode_ &&
      other.toString_ == toString_ &&
      other.get == get;

  @override
  int get hashCode => Object.hash(Digest, hashCode_, toString_, get);

  @override
  String toString() => 'Digest($hashCode_, $toString_, $get)';
}

sealed class Source {
  const Source();

  String get get;
}

final class Cache extends Source {
  const Cache(this.get);

  @override
  final String get;

  @override
  bool operator ==(Object other) => other is Cache && other.get == get;

  @override
  int get hashCode => Object.hash(Cache, get);

  @override
  String toString() => 'Cache($get)';
}

final class Network extends Source {
  const Network(this.get, this.retry);

  @override
  final String get;

  final bool retry;

  @override
  bool operator ==(Object other) =>
      other is Network && other.get == get && other.retry == retry;

  @override
  int get hashCode => Object.hash(Network, get, retry);

  @override
  String toString() => 'Network($get, $retry)';
}

Pair swap(Pair pair) => Pair(pair.other, pair.this_);

String get(Source source) => source.get;

String codeOf(Digest digest) => switch (digest) {
  Digest(hashCode_: final hashCode, get: final get_) => hashCode + get_,
};

String label(Source source) => switch (source) {
  Cache(get: final key) => key,
  Network(get: final key, :final retry) => retry ? key + '?' : key,
};

Digest relabel(Digest digest) =>
    Digest(digest.toString_, digest.hashCode_, digest.get);
