using DafnyDart.Model;

namespace DafnyDart.Emit;

/// <summary>Writes a datatype as an enum, a final class, or a sealed class with its subclasses.</summary>
public sealed class DatatypeEmitter {
  private readonly NameTable names;
  private readonly TypeEmitter types;
  private readonly DocComments docs;

  /// <summary>Creates the emitter for one library.</summary>
  public DatatypeEmitter(NameTable names, TypeEmitter types, DocComments docs) {
    this.names = names;
    this.types = types;
    this.docs = docs;
  }

  /// <summary>Returns the top-level Dart declarations of a datatype, in order.</summary>
  public IEnumerable<string> Emit(IndDatatypeDecl datatype) => Datatypes.ShapeOf(datatype) switch {
    DatatypeShape.Enum => [Enum(datatype)],
    DatatypeShape.Record => [docs.Of(datatype) + FinalClass(datatype, datatype.Ctors[0], names.Of(datatype), parent: "")],
    _ => [SealedClass(datatype), .. datatype.Ctors.Select(ctor => docs.Of(ctor)
      + FinalClass(datatype, ctor, names.Of(ctor), $" extends {names.Of(datatype)}{TypeEmitter.Parameters(datatype.TypeArgs)}"))],
  };

  private string Enum(IndDatatypeDecl datatype) {
    var values = "";
    foreach (var ctor in datatype.Ctors) {
      var doc = docs.Of(ctor);
      values += (doc == "" ? "" : values == "" ? "\n" : "\n\n") + $"{doc}{names.Of(ctor)}, ";
    }

    return $"{docs.Of(datatype)}enum {names.Of(datatype)} {{ {values}}}";
  }

  private string SealedClass(IndDatatypeDecl datatype) {
    var name = names.Of(datatype);
    var getters = Datatypes.CompiledFields(datatype.Ctors[0])
      .Where(field => Datatypes.IsInEveryConstructor(datatype, field.Name))
      .Select(field => $"{docs.Of(field)}{types.Written(field.Type)} get {NameTable.Field(field)};");
    return $"{docs.Of(datatype)}sealed class {name}{TypeEmitter.Parameters(datatype.TypeArgs)} "
      + Members([$"const {name}();", .. getters]);
  }

  private string FinalClass(IndDatatypeDecl datatype, DatatypeCtor ctor, string name, string parent) {
    var fields = Datatypes.CompiledFields(ctor).ToList();
    var fieldNames = fields.Select(NameTable.Field).ToList();
    var isSealed = parent != "";
    var declarations = fields.Select((field, i) =>
      docs.Of(field)
      + (isSealed && Datatypes.IsInEveryConstructor(datatype, field.Name) ? "@override\n" : "")
      + $"final {types.Written(field.Type)} {fieldNames[i]};");

    // Equality looks at the contents and not at the type arguments, so that it stays symmetric.
    var self = name + TypeEmitter.Brackets(datatype.TypeArgs.Select(_ => "Object?"));
    var equality = string.Join(" && ", fieldNames
      .Select(f => $"other.{f} == {(f == "other" ? "this.other" : f)}") // the parameter would hide a field `other`
      .Prepend($"other is {self}"));
    var hash = fields.Count == 0 ? $"({name}).hashCode" : $"Object.hash({name}, {string.Join(", ", fieldNames)})";
    var text = string.Join(", ", fieldNames.Select(f => $"${f}"));
    return $"final class {name}{TypeEmitter.Parameters(datatype.TypeArgs)}{parent} " + Members([
      $"const {name}({string.Join(", ", fieldNames.Select(f => $"this.{f}"))});",
      .. declarations,
      $"@override\nbool operator ==(Object other) => {equality};",
      $"@override\nint get hashCode => {hash};",
      $"@override\nString toString() => '{name}({text})';",
    ]);
  }

  private static string Members(IEnumerable<string> members) => $"{{\n{string.Join("\n\n", members)}\n}}";
}
