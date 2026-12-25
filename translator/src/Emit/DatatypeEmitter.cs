using DafnyDart.Model;

namespace DafnyDart.Emit;

/// <summary>Writes a datatype as an enum, a final class, or a sealed class with its subclasses.</summary>
public sealed class DatatypeEmitter {
  private readonly NameTable names;
  private readonly TypeEmitter types;
  private readonly DocComments docs;
  private readonly ParameterEmitter parameters;

  /// <summary>Creates the emitter for one library.</summary>
  public DatatypeEmitter(NameTable names, TypeEmitter types, DocComments docs) {
    this.names = names;
    this.types = types;
    this.docs = docs;
    parameters = new ParameterEmitter(names, types);
  }

  /// <summary>Returns the top-level Dart declarations of a datatype, in order.</summary>
  public IEnumerable<string> Emit(IndDatatypeDecl datatype) => names.ShapeOf(datatype) switch {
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
      .Select(field => $"{docs.Of(field)}{types.Written(field.Type)} get {names.Field(datatype, field)};")
      .ToList();
    return $"{docs.Of(datatype)}sealed class const {name}{TypeEmitter.Parameters(datatype.TypeArgs)}()"
      + (getters.Count == 0 ? ";" : $" {Members(getters)}");
  }

  private string FinalClass(IndDatatypeDecl datatype, DatatypeCtor ctor, string name, string parent) {
    var fields = Datatypes.CompiledFields(ctor).ToList();
    var fieldNames = fields.Select(field => names.Field(datatype, field)).ToList();
    var isSealed = parent != "";
    var header = parameters.List(fields, field => (
      docs.Of(field) + (isSealed && Datatypes.IsInEveryConstructor(datatype, field.Name) ? "@override " : ""),
      $"final {types.Written(field.Type)} {names.Field(datatype, field)}"));

    // Equality looks at the contents and not at the type arguments, so that it stays symmetric.
    var self = name + TypeEmitter.Brackets(datatype.TypeArgs.Select(_ => "Object?"));
    var equality = string.Join(" && ", fieldNames
      .Select(f => $"other.{f} == {(f == "other" ? "this.other" : f)}") // the parameter would hide a field `other`
      .Prepend($"other is {self}"));
    var hash = fields.Count == 0 ? $"({name}).hashCode" : $"Object.hash({name}, {string.Join(", ", fieldNames)})";
    var text = string.Join(", ", fieldNames.Select(f => $"${f}"));
    // A subclass is private itself, so its constructor needs no name.
    var constructor = !isSealed && names.IsProvidedOnly(datatype) ? "._" : "";
    return $"final class const {name}{TypeEmitter.Parameters(datatype.TypeArgs)}{constructor}({header}){parent} " + Members([
      $"@override\nbool operator ==(Object other) => {equality};",
      $"@override\nint get hashCode => {hash};",
      $"@override\nString toString() => '{name}({text})';",
    ]);
  }

  private static string Members(IEnumerable<string> members) => $"{{\n{string.Join("\n\n", members)}\n}}";
}
