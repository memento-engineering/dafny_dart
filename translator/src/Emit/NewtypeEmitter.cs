using DafnyDart.Model;

namespace DafnyDart.Emit;

/// <summary>Writes a bounded newtype as an extension type over int with a checking constructor.</summary>
public sealed class NewtypeEmitter {
  private readonly NameTable names;
  private readonly DocComments docs;

  /// <summary>Creates the emitter for one library.</summary>
  public NewtypeEmitter(NameTable names, DocComments docs) {
    this.names = names;
    this.docs = docs;
  }

  /// <summary>Returns the extension type.</summary>
  public string Emit(NewtypeDecl newtype) {
    var name = names.Of(newtype);
    var range = NewtypeRange.Of(newtype)
      ?? throw new RefusalException(newtype.NameNode.Origin, $"newtype '{newtype.Name}'", "its constraint is not a range");
    return $$"""
      {{docs.Of(newtype)}}extension type {{name}}._(int _value) implements int {
      /// Creates a [{{name}}] from an integer in its range.
      ///
      /// Throws a [RangeError] unless `{{range.Low}} <= value <= {{range.High}}`.
      {{name}}(int value) : this._(RangeError.checkValueInInterval(value, {{range.Low}}, {{range.High}}, 'value'));
      }
      """;
  }
}
