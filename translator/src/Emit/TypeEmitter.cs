using DafnyDart.Model;

namespace DafnyDart.Emit;

/// <summary>Writes Dafny types as Dart types, and remembers whether the runtime package is needed.</summary>
public sealed class TypeEmitter {
  private readonly NameTable names;

  /// <summary>Creates the emitter for one library, whose strings are as <paramref name="codePoints"/> says.</summary>
  public TypeEmitter(NameTable names, bool codePoints) {
    this.names = names;
    CodePoints = codePoints;
  }

  /// <summary>Whether a string is a <c>ValueString</c> in this library, and not a Dart <c>String</c>.</summary>
  public bool CodePoints { get; }

  /// <summary>Whether anything written so far needs the import of the runtime package.</summary>
  public bool UsesRuntime { get; private set; }

  /// <summary>Marks the runtime package as used and returns <paramref name="name"/>, which it declares.</summary>
  public string Runtime(string name) {
    UsesRuntime = true;
    return name;
  }

  /// <summary>A type the author wrote, in a signature, field or synonym: type synonyms stay.</summary>
  public string Written(Type type) => Write(type.Normalize(), Written);

  /// <summary>A type the translator derives, for a final or a type argument: synonyms are expanded.</summary>
  public string Derived(Type type) => Write(type.NormalizeExpand(), Derived);

  /// <summary>Type arguments the translator derives, with their brackets, or nothing.</summary>
  public string DerivedArguments(IEnumerable<Type> types) => Brackets(types.Select(Derived));

  /// <summary>Type parameters with their brackets, or nothing.</summary>
  public string Parameters(IEnumerable<TypeParameter> parameters) => Brackets(parameters.Select(names.Of));

  /// <summary>Joins type arguments and puts them in brackets, or returns nothing when there are none.</summary>
  public static string Brackets(IEnumerable<string> arguments) {
    var joined = string.Join(", ", arguments);
    return joined == "" ? "" : $"<{joined}>";
  }

  private string Write(Type type, System.Func<Type, string> argument) {
    switch (type) {
      case BoolType: return "bool";
      case IntType: return "BigInt";
      case CharType when CodePoints: return "int";
      case RealType: return Runtime("Rational");
      case SeqType when TypeFacts.IsString(type): return CodePoints ? Runtime("ValueString") : "String";
      case SeqType seq: return $"{Runtime("ValueSeq")}<{argument(seq.Arg)}>";
      case SetType { Finite: true } set: return $"{Runtime("ValueSet")}<{argument(set.Arg)}>";
      case MapType { Finite: true } map: return $"{Runtime("ValueMap")}<{argument(map.Domain)}, {argument(map.Range)}>";
      case UserDefinedType when TypeFacts.ArrowOf(type) is { } arrow:
        return $"{argument(arrow.Result)} Function({string.Join(", ", arrow.Parameters.Select(argument))})";
      case UserDefinedType user when TypeFacts.StandsFor(user) is { } meant:
        return argument(meant);
      case UserDefinedType user:
        switch (user.ResolvedClass) {
          case TypeParameter parameter: return names.Of(parameter);
          case TupleTypeDecl { Dims: >= 2 }: return $"({string.Join(", ", user.TypeArgs.Select(argument))})";
          case { } nat when TypeFacts.IsNat(nat): return "BigInt";
          case IndDatatypeDecl or NewtypeDecl: return names.Of(user.ResolvedClass) + Brackets(user.TypeArgs.Select(argument));
          case TypeSynonymDecl and not SubsetTypeDecl: return names.Of(user.ResolvedClass);
        }

        break;
    }

    throw new RefusalException(type.Origin, $"type '{type}'", "the translator has no Dart for it");
  }
}
