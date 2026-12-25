namespace DafnyDart.Model;

/// <summary>
/// The type parameters whose values a declaration holds in a sequence; see "Types" in docs/subset.md.
/// A sequence of characters is a <c>ValueString</c> and not a <c>ValueSeq</c>, so <c>char</c> is no
/// type argument for one of these.
///
/// A type parameter of a function or a datatype is one when a type in its signature or its compiled
/// fields contains a sequence of it, or a datatype that is given it for an element parameter. Function
/// bodies do not count: a sequence that stays inside generic code is a <c>ValueSeq</c> throughout.
/// </summary>
public sealed class ElementParameters {
  private readonly HashSet<TypeParameter> found = [];

  /// <summary>Finds them in every declaration of the program.</summary>
  public ElementParameters(CompiledProgram program) {
    var generic = program.Declarations.Select(Signature).Where(s => s.Parameters.Count > 0).ToList();

    // The least fixed point: one that is found can make another one, also in a recursive datatype.
    int before;
    do {
      before = found.Count;
      foreach (var (parameters, types) in generic) {
        found.UnionWith(parameters.Where(p => types.Any(type => Holds(type, p))).ToList());
      }
    } while (found.Count > before);
  }

  /// <summary>Whether the declaration of the type parameter holds a sequence of it.</summary>
  public bool Contains(TypeParameter parameter) => found.Contains(parameter);

  private static (List<TypeParameter> Parameters, List<Type> Types) Signature(Declaration declaration) => declaration switch {
    Function function =>
      (function.TypeArgs, [.. function.Ins.Where(p => !p.IsGhost).Select(p => p.Type), function.ResultType]),
    DatatypeDecl datatype =>
      (datatype.TypeArgs, [.. datatype.Ctors.SelectMany(Datatypes.CompiledFields).Select(field => field.Type)]),
    _ => ([], []),
  };

  private bool Holds(Type type, TypeParameter parameter) {
    type = TypeFacts.Expand(type);
    return type switch {
      SeqType seq when IsParameter(seq.Arg, parameter) => true,
      UserDefinedType { ResolvedClass: DatatypeDecl datatype } user when datatype.TypeArgs.Zip(user.TypeArgs)
        .Any(pair => found.Contains(pair.First) && IsParameter(pair.Second, parameter)) => true,
      _ => type.TypeArgs.Any(argument => Holds(argument, parameter)),
    };
  }

  private static bool IsParameter(Type type, TypeParameter parameter) =>
    TypeFacts.Expand(type) is UserDefinedType { ResolvedClass: TypeParameter named } && named == parameter;
}
