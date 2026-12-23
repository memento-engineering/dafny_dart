// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

sealed class const Size() {
  BigInt get amount;
}

final class const Small(@override final BigInt amount) extends Size {
  @override
  bool operator ==(Object other) => other is Small && other.amount == amount;

  @override
  int get hashCode => Object.hash(Small, amount);

  @override
  String toString() => 'Small($amount)';
}

final class const Large(@override final BigInt amount) extends Size {
  @override
  bool operator ==(Object other) => other is Large && other.amount == amount;

  @override
  int get hashCode => Object.hash(Large, amount);

  @override
  String toString() => 'Large($amount)';
}

/// `older` is a mark for the proof.
bool isLarge(Size size) => size.amount > BigInt.from(10);
