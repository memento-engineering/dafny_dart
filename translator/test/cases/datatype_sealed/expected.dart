// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

/// Where a citation points. Every constructor has the field [text].
sealed class Target {
  const Target();

  String get text;
}

final class Local extends Target {
  const Local(this.text);

  @override
  final String text;

  @override
  bool operator ==(Object other) => other is Local && other.text == text;

  @override
  int get hashCode => Object.hash(Local, text);

  @override
  String toString() => 'Local($text)';
}

final class Remote extends Target {
  const Remote(this.register, this.text);

  final String register;

  @override
  final String text;

  @override
  bool operator ==(Object other) =>
      other is Remote && other.register == register && other.text == text;

  @override
  int get hashCode => Object.hash(Remote, register, text);

  @override
  String toString() => 'Remote($register, $text)';
}

/// The state of an entry.
sealed class Status {
  const Status();
}

final class Accepted extends Status {
  const Accepted();

  @override
  bool operator ==(Object other) => other is Accepted;

  @override
  int get hashCode => (Accepted).hashCode;

  @override
  String toString() => 'Accepted()';
}

final class Rejected extends Status {
  const Rejected();

  @override
  bool operator ==(Object other) => other is Rejected;

  @override
  int get hashCode => (Rejected).hashCode;

  @override
  String toString() => 'Rejected()';
}

final class Superseded extends Status {
  const Superseded(this.successor);

  final Target successor;

  @override
  bool operator ==(Object other) =>
      other is Superseded && other.successor == successor;

  @override
  int get hashCode => Object.hash(Superseded, successor);

  @override
  String toString() => 'Superseded($successor)';
}

String textOf(Target target) => target.text;

bool isRemote(Target target) => target is Remote;

bool isLive(Status status) => status is! Rejected && status is! Superseded;

String describe(Status status) => switch (status) {
  Accepted() => 'accepted',
  Rejected() => 'rejected',
  Superseded(:final successor) => 'superseded by ' + successor.text,
};

Status supersede(Target target) => Superseded(target);

Status reject() => const Rejected();

bool same(Status a, Status b) => a == b;
