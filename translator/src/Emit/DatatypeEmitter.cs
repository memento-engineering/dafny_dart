using DafnyDart.Model;

namespace DafnyDart.Emit;

/// <summary>Writes a datatype as an enum, a final class, or a sealed class with its subclasses.</summary>
public sealed class DatatypeEmitter {
  private readonly NameTable names;
  private readonly TypeEmitter types;
  private readonly DocComments docs;
  private readonly FunctionEmitter functions;
  private readonly ParameterEmitter parameters;

  /// <summary>Creates the emitter for one library, whose methods <paramref name="functions"/> writes.</summary>
  public DatatypeEmitter(NameTable names, TypeEmitter types, DocComments docs, FunctionEmitter functions) {
    this.names = names;
    this.types = types;
    this.docs = docs;
    this.functions = functions;
    parameters = new ParameterEmitter(names, types);
  }

  /// <summary>Returns the top-level Dart declarations of a datatype, in order.</summary>
  public IEnumerable<string> Emit(IndDatatypeDecl datatype) => names.ShapeOf(datatype) switch {
    DatatypeShape.Enum => [Enum(datatype)],
    DatatypeShape.Record => [docs.Of(datatype) + FinalClass(datatype, datatype.Ctors[0], names.Of(datatype), parent: "",
      Methods(datatype))],
    _ => [SealedClass(datatype), .. datatype.Ctors.Select(ctor => docs.Of(ctor)
      + FinalClass(datatype, ctor, names.Of(ctor), $" extends {names.Of(datatype)}{types.Parameters(datatype.TypeArgs)}", methods: []))],
  };

  // The functions declared in the datatype. They are written once, on the class that stands for the
  // datatype, and no subclass overrides one.
  private IEnumerable<string> Methods(IndDatatypeDecl datatype) => Datatypes.Functions(datatype).Select(functions.Emit);

  private string Enum(IndDatatypeDecl datatype) {
    var values = "";
    foreach (var ctor in datatype.Ctors) {
      var doc = docs.Of(ctor);
      values += (doc == "" ? "" : values == "" ? "\n" : "\n\n") + $"{doc}{names.Of(ctor)}, ";
    }

    var methods = string.Join("\n\n", Methods(datatype));
    var body = methods == "" ? values : $"{values.TrimEnd(',', ' ')};\n\n{methods}\n";
    return $"{docs.Of(datatype)}enum {names.Of(datatype)} {{ {body}}}";
  }

  private string SealedClass(IndDatatypeDecl datatype) {
    var name = names.Of(datatype);
    var members = Datatypes.CompiledFields(datatype.Ctors[0])
      .Where(field => Datatypes.IsInEveryConstructor(datatype, field.Name))
      .Select(field => $"{docs.Of(field)}{types.Written(field.Type)} get {names.Field(datatype, field)};")
      .Concat(NullableMembers(datatype))
      .Concat(Methods(datatype))
      .ToList();
    return $"{docs.Of(datatype)}sealed class const {name}{types.Parameters(datatype.TypeArgs)}()"
      + (members.Count == 0 ? ";" : $" {Body(members)}");
  }

  // The two members that the Dafny does not declare: the conversions from and to a nullable value, which
  // Dafny cannot express, on a datatype that its author marked. Only Dart callers use them.
  private IEnumerable<string> NullableMembers(IndDatatypeDecl datatype) {
    if (!Datatypes.IsNullable(datatype)) {
      return [];
    }

    // The checker accepts the mark only on a datatype with two constructors, one of them with one field.
    var some = datatype.Ctors.Single(ctor => Datatypes.CompiledFields(ctor).Any());
    var none = datatype.Ctors.Single(ctor => ctor != some);
    var field = Datatypes.CompiledFields(some).Single();
    var type = types.Written(field.Type);
    var arguments = types.Parameters(datatype.TypeArgs);
    // No type and no type parameter can be named `value`, so the parameter hides nothing.
    var argument = field.IsNameOnly ? $"{names.FieldArgument(field)}: value" : "value";
    var empty = $"{(arguments == "" ? "const " : "")}{names.Of(none)}{arguments}()";
    var name = names.Field(datatype, field);
    var cases = datatype.Ctors.Select(ctor => ctor == some
      ? $"{names.Of(some)}(:final {name}) => {name},\n"
      : $"{names.Of(none)}() => null,\n");
    return [
      $"/// Returns [{names.Of(none)}] for null, and a [{names.Of(some)}] of any other value.\n"
        + $"factory {names.Of(datatype)}.{Datatypes.FromNullable}({type}? value) => "
        + $"value == null ? {empty} : {names.Of(some)}{arguments}({argument});",
      $"/// The value of a [{names.Of(some)}], or null for [{names.Of(none)}].\n"
        + $"{type}? get {Datatypes.OrNull} => switch (this) {{\n{string.Concat(cases)}}};",
    ];
  }

  private string FinalClass(IndDatatypeDecl datatype, DatatypeCtor ctor, string name, string parent,
    IEnumerable<string> methods) {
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
    return $"final class const {name}{types.Parameters(datatype.TypeArgs)}{constructor}({header}){parent} " + Body([
      $"@override\nbool operator ==(Object other) => {equality};",
      $"@override\nint get hashCode => {hash};",
      $"@override\nString toString() => '{name}({text})';",
      .. methods,
    ]);
  }

  private static string Body(IEnumerable<string> members) => $"{{\n{string.Join("\n\n", members)}\n}}";
}
