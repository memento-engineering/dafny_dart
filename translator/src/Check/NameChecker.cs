using DafnyDart.Model;

namespace DafnyDart.Check;

/// <summary>Names every accepted declaration and refuses names that would meet in Dart.</summary>
public sealed class NameChecker {
  private readonly CompiledProgram program;
  private readonly Refusals refusals;
  private readonly NameTable names;
  private readonly HashSet<Declaration> hiddenByMember = [];

  /// <summary>Creates a checker that adds what it refuses to <paramref name="refusals"/>.</summary>
  public NameChecker(CompiledProgram program, Refusals refusals) {
    this.program = program;
    this.refusals = refusals;
    names = new NameTable(program);
  }

  /// <summary>
  /// Builds the name table of the library from the declarations that are <paramref name="accepted"/>, and
  /// from the functions declared in their datatypes that are not <paramref name="refused"/>.
  /// </summary>
  public NameTable Check(IReadOnlyList<Declaration> accepted, IReadOnlySet<Declaration> refused) {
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

    foreach (var datatype in accepted.OfType<DatatypeDecl>()) {
      CheckMembers(datatype, Datatypes.Functions(datatype).Where(f => !refused.Contains(f)).ToList());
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

  // The functions declared in a datatype get their names, and every clash inside its class is refused.
  private void CheckMembers(DatatypeDecl datatype, List<Function> declared) {
    declared.ForEach(function => CheckTypeParameters(function.TypeArgs));
    var functions = declared.Where(f => !RefusesSpelling(f.Name, f.NameNode.Origin)).ToList();
    foreach (var function in functions) {
      names.AddMember(function, TopLevelName(NameRules.Function(function.Name), program.IsPublic(function)));
    }

    var byName = new Dictionary<string, Function>();
    foreach (var function in functions) {
      CheckMember(datatype, function);
      var name = names.Of(function);
      if (!byName.TryAdd(name, function)) {
        Refuse(function.NameNode.Origin, name,
          $"the functions '{byName[name].Name}' and '{function.Name}' of datatype '{datatype.Name}' would both have this name in the Dart class; rename one");
      }
    }

    if (functions.Count > 0) {
      CheckHiddenFunctions(datatype);
    }

    // With or without functions, so that adding one never makes an accepted name a refused one.
    if (Datatypes.IsNullable(datatype)) {
      CheckNullableMember(datatype, functions, Datatypes.FromNullable);
      CheckNullableMember(datatype, functions, Datatypes.OrNull);
    }

    foreach (var parameter in datatype.TypeArgs.Concat(functions.SelectMany(f => f.TypeArgs))) {
      if (byName.TryGetValue(names.Of(parameter), out var function)) {
        Refuse(parameter.NameNode.Origin, names.Of(parameter),
          $"the type parameter '{parameter.Name}' and the function '{function.Name}' of datatype '{datatype.Name}' would both have this name; rename one");
      }
    }

    foreach (var function in functions) {
      foreach (var parameter in function.TypeArgs) {
        if (datatype.TypeArgs.FirstOrDefault(p => names.Of(p) == names.Of(parameter)) is { } outer) {
          Refuse(parameter.NameNode.Origin, names.Of(parameter),
            $"the type parameter '{parameter.Name}' of function '{function.Name}' and the type parameter '{outer.Name}' of datatype '{datatype.Name}' would both have this name; rename one");
        }
      }
    }
  }

  // What a method meets in its class and in the library around it.
  private void CheckMember(DatatypeDecl datatype, Function function) {
    var name = names.Of(function);
    var origin = function.NameNode.Origin;
    if (datatype.Ctors.FirstOrDefault(c => FieldNamed(c, name) != null) is { } owner) {
      Refuse(origin, name,
        $"the function '{function.Name}' and the field '{FieldNamed(owner, name)!.Name}' of constructor '{owner.Name}' would both have this name in the Dart class; rename one");
    }

    var isEnum = program.ShapeOf(datatype) == DatatypeShape.Enum;
    if (NameRules.IsObjectMember(name)) {
      Refuse(origin, name, $"the function '{function.Name}' would replace '{name}', a member that every Dart object has; rename the function");
    } else if (isEnum && NameRules.IsEnumMember(name)) {
      Refuse(origin, name, $"the function '{function.Name}' would replace '{name}', a member that every Dart enum has; rename the function");
    } else if (isEnum && ValueNamed(datatype, name) is { } value) {
      Refuse(origin, name, $"the function '{function.Name}' and the constructor '{value.Name}' would both have this name in the Dart enum; rename one");
    }

    if (names.TopLevel(name) is { } hidden) {
      Refuse(origin, name,
        $"the function '{function.Name}' of datatype '{datatype.Name}' would hide '{hidden.Name}', a declaration of the Dart library, inside its class; rename one");
    }
  }

  // What a member that the attribute adds meets in the class and in the library around it. The names of
  // these members are fixed, so the other declaration has to give way.
  private void CheckNullableMember(DatatypeDecl datatype, List<Function> functions, string member) {
    var added = $"the member '{member}' that {{:{Datatypes.NullableAttribute}}} gives datatype '{datatype.Name}'";
    foreach (var ctor in datatype.Ctors) {
      if (FieldNamed(ctor, member) is { } field) {
        Refuse(field.Origin, member,
          $"the field '{field.Name}' of constructor '{ctor.Name}' and {added} would both have this name in the Dart class; rename the field");
      }
    }

    foreach (var function in functions.Where(f => names.Of(f) == member)) {
      Refuse(function.NameNode.Origin, member,
        $"the function '{function.Name}' and {added} would both have this name in the Dart class; rename the function");
    }

    foreach (var parameter in datatype.TypeArgs.Where(p => names.Of(p) == member)) {
      Refuse(parameter.NameNode.Origin, member,
        $"the type parameter '{parameter.Name}' and {added} would both have this name in the Dart class; rename the type parameter");
    }

    // One report for each declaration: renaming it settles the clash with every marked datatype.
    if (names.TopLevel(member) is { } hidden && hiddenByMember.Add(hidden)) {
      Refuse(hidden.NameNode.Origin, member,
        $"{added} would hide '{hidden.Name}', a declaration of the Dart library, inside its class; rename '{hidden.Name}'");
    }
  }

  // The class that holds the methods has other members too, and a method that calls a function of the
  // library with such a name would reach the member.
  private void CheckHiddenFunctions(DatatypeDecl datatype) {
    var shape = program.ShapeOf(datatype);
    if (shape == DatatypeShape.Enum) {
      foreach (var ctor in datatype.Ctors.Where(c => NameRules.Problem(c.Name) == null)) {
        CheckHides(datatype, ctor.Name, names.Of(ctor), ctor.NameNode.Origin);
      }
    } else {
      foreach (var field in Datatypes.CompiledFields(datatype.Ctors[0])
        .Where(f => Datatypes.IsInEveryConstructor(datatype, f.Name) && NameRules.Problem(f.Name) == null)) {
        CheckHides(datatype, field.Name, names.Field(datatype, field), field.Origin);
      }
    }

    string[] members = shape switch {
      DatatypeShape.Enum => ["values"],
      DatatypeShape.Record => ["hashCode", "toString"],
      _ => [],
    };
    foreach (var member in members) {
      // One report for each function: renaming it settles the clash with every datatype.
      if (names.TopLevel(member) is Function function && hiddenByMember.Add(function)) {
        Refuse(function.NameNode.Origin, member,
          $"the member '{member}' of the class of datatype '{datatype.Name}' would hide the function '{function.Name}' from the functions of the datatype; rename the function");
      }
    }
  }

  // Every field with the name of a type is refused elsewhere, but an enum value may have one.
  private void CheckHides(DatatypeDecl datatype, string dafnyName, string name, IOrigin origin) {
    if (names.TopLevel(name) is { } hidden && (hidden is Function || program.ShapeOf(datatype) == DatatypeShape.Enum)) {
      Refuse(origin, name,
        $"'{dafnyName}' of datatype '{datatype.Name}' would hide '{hidden.Name}', a declaration of the Dart library, from the functions of the datatype; rename one");
    }
  }

  private Formal? FieldNamed(DatatypeCtor ctor, string name) =>
    Datatypes.CompiledFields(ctor).FirstOrDefault(field => names.Field(ctor.EnclosingDatatype!, field) == name);

  private DatatypeCtor? ValueNamed(DatatypeDecl datatype, string name) =>
    datatype.Ctors.FirstOrDefault(ctor => NameRules.Problem(ctor.Name) == null && names.Of(ctor) == name);

  private bool RefusesSpelling(string name, IOrigin origin) {
    if (NameRules.Problem(name) is not { } problem) {
      return false;
    }

    Refuse(origin, name, problem);
    return true;
  }

  private void Refuse(IOrigin origin, string name, string reason) => refusals.Add(origin, $"name '{name}'", reason);
}
