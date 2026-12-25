using DafnyDart.Model;

namespace DafnyDart.Check;

/// <summary>Names every accepted declaration and refuses names that would meet in Dart.</summary>
public sealed class NameChecker {
  private readonly CompiledProgram program;
  private readonly Refusals refusals;
  private readonly NameTable names;

  /// <summary>Creates a checker that adds what it refuses to <paramref name="refusals"/>.</summary>
  public NameChecker(CompiledProgram program, Refusals refusals) {
    this.program = program;
    this.refusals = refusals;
    names = new NameTable(program);
  }

  /// <summary>Builds the name table of the library.</summary>
  public NameTable Check(IReadOnlyList<Declaration> accepted) {
    foreach (var declaration in accepted) {
      AddTopLevel(declaration, declaration is Function ? NameRules.Function(declaration.Name) : declaration.Name,
        program.IsPublic(declaration));
      if (declaration is DatatypeDecl datatype) {
        AddConstructors(datatype);
      }
    }

    // Fields are compared with the names of types, so they wait until all types are in the table.
    var types = accepted.OfType<TopLevelDecl>()
      .Concat(accepted.OfType<DatatypeDecl>().Where(d => program.ShapeOf(d) == DatatypeShape.Sealed)
        .SelectMany(d => d.Ctors).Cast<Declaration>())
      .Where(d => NameRules.Problem(d.Name) == null)
      .Select(d => TopLevelName(d.Name, d is DatatypeCtor c ? ShowsConstructors(c.EnclosingDatatype!) : program.IsPublic(d)))
      .ToHashSet();
    foreach (var datatype in accepted.OfType<DatatypeDecl>()) {
      CheckTypeParameters(datatype.TypeArgs);
      foreach (var ctor in datatype.Ctors) {
        CheckFields(ctor, types);
      }
    }

    foreach (var function in accepted.OfType<Function>()) {
      CheckTypeParameters(function.TypeArgs);
    }

    return names;
  }

  private void AddConstructors(DatatypeDecl datatype) {
    switch (program.ShapeOf(datatype)) {
      case DatatypeShape.Record:
        break; // the class has the name of the type
      case DatatypeShape.Sealed:
        foreach (var ctor in datatype.Ctors) {
          AddTopLevel(ctor, ctor.Name, ShowsConstructors(datatype));
        }

        break;
      case DatatypeShape.Enum:
        var taken = new HashSet<string>();
        foreach (var ctor in datatype.Ctors) {
          if (RefusesSpelling(ctor.Name, ctor.NameNode.Origin)) {
            continue;
          }

          var name = NameRules.Plain(NameRules.LowerCamel(ctor.Name), program.CodePoints);
          if (NameRules.IsEnumMember(name) || name == TopLevelName(datatype.Name, program.IsPublic(datatype))) {
            Refuse(ctor.NameNode.Origin, name, "a Dart enum cannot have a value of this name; rename the constructor");
          } else if (!taken.Add(name)) {
            Refuse(ctor.NameNode.Origin, name, $"two constructors of '{datatype.Name}' would be this enum value; rename one");
          }

          names.AddEnumValue(ctor, name);
        }

        break;
    }
  }

  private bool ShowsConstructors(DatatypeDecl datatype) => program.IsPublic(datatype) && !program.IsProvidedOnly(datatype);

  private void AddTopLevel(Declaration declaration, string dafnyName, bool isPublic) {
    if (RefusesSpelling(declaration.Name, declaration.NameNode.Origin)) {
      return;
    }

    var name = TopLevelName(dafnyName, isPublic);
    if (declaration is not Function && NameRules.IsNoTypeName(name)) {
      Refuse(declaration.NameNode.Origin, name, NoTypeName);
    } else if (names.AddTopLevel(declaration, name) is { } other) {
      Refuse(declaration.NameNode.Origin, name,
        $"'{declaration.Name}' and '{other.Name}' would both have this name in the Dart library; rename one");
    }
  }

  private const string NoTypeName = "no type of the Dart library can have this name; rename it, with a capital first letter";

  private string TopLevelName(string name, bool isPublic) =>
    NameRules.Plain(isPublic ? name : "_" + name, program.CodePoints);

  private void CheckTypeParameters(List<TypeParameter> parameters) {
    var taken = new HashSet<string>();
    foreach (var parameter in parameters) {
      var origin = parameter.NameNode.Origin;
      var name = names.Of(parameter);
      if (parameter.Name.StartsWith('_')) {
        Refuse(origin, parameter.Name, "Dafny made up this type parameter for a type written without its arguments; write them out");
      } else if (RefusesSpelling(parameter.Name, origin)) {
        // reported
      } else if (NameRules.IsNoTypeName(name)) {
        Refuse(origin, name, NoTypeName);
      } else if (names.IsTopLevel(name)) {
        Refuse(origin, name, "the type parameter would hide a declaration of the Dart library; rename one");
      } else if (!taken.Add(name)) {
        Refuse(origin, name, "two type parameters would share this Dart name; rename one");
      }
    }
  }

  private void CheckFields(DatatypeCtor ctor, HashSet<string> types) {
    var taken = ctor.EnclosingDatatype!.TypeArgs.Select(names.Of).ToHashSet();
    foreach (var field in Datatypes.CompiledFields(ctor)) {
      if (RefusesSpelling(field.Name, field.Origin)) {
        continue;
      }

      var name = names.Field(ctor.EnclosingDatatype, field);
      if (types.Contains(name)) {
        Refuse(field.Origin, name, "the field would hide a type of the Dart library inside its class; rename one");
      } else if (!taken.Add(name)) {
        Refuse(field.Origin, name, $"two names of constructor '{ctor.Name}' would be the same in Dart; rename one");
      }
    }
  }

  private bool RefusesSpelling(string name, IOrigin origin) {
    if (NameRules.Problem(name) is not { } problem) {
      return false;
    }

    Refuse(origin, name, problem);
    return true;
  }

  private void Refuse(IOrigin origin, string name, string reason) => refusals.Add(origin, $"name '{name}'", reason);
}
