using DafnyDart.Model;

namespace DafnyDart.Emit;

/// <summary>Writes a bounded newtype as an extension type over int with a checking constructor.</summary>
public sealed class NewtypeEmitter {
  private readonly NameTable names;
  private readonly TypeEmitter types;
  private readonly DocComments docs;

  /// <summary>Creates the emitter for one library.</summary>
  public NewtypeEmitter(NameTable names, TypeEmitter types, DocComments docs) {
    this.names = names;
    this.types = types;
    this.docs = docs;
  }

  /// <summary>Returns the extension type.</summary>
  public string Emit(NewtypeDecl newtype) {
    var name = names.Of(newtype);
    var range = NewtypeRange.Of(newtype)
      ?? throw new RefusalException(newtype.NameNode.Origin, $"newtype '{newtype.Name}'", "its constraint is not a range");
    var (low, high) = (IntLiteral.Of(range.Low), IntLiteral.Of(range.High));
    // The check states what is in range, because every comparison with JavaScript's NaN is false.
    // RangeError.checkValueInInterval asks what is out of range, and lets NaN through.
    // JavaScript's negative zero passes the check of a range that holds zero.
    var value = range.Low.Sign <= 0 && range.High.Sign >= 0 ? $"value.{types.Runtime("withoutNegativeZero")}" : "value";
    return $$"""
      {{docs.Of(newtype)}}extension type const {{name}}._(int _value) implements int {
      /// Creates a [{{name}}] from an integer in its range.
      ///
      /// Throws a [RangeError] unless `{{low}} <= value <= {{high}}`.
      factory(int value) {
      if (value >= {{low}} && value <= {{high}}) {
      return {{name}}._({{value}});
      }
      throw RangeError.range(value, {{low}}, {{high}}, 'value');
      }
      }
      """;
  }
}
