namespace DafnyDart.Model;

/// <summary>
/// The type parameters whose values a declaration holds in a sequence; see "Types" in docs/subset.md.
/// A sequence of characters is a <c>ValueString</c> and not a <c>ValueSeq</c>, so <c>char</c> is no
/// type argument for one of these.
///
/// A type parameter of a function or a datatype is one when a type in its signature or its compiled
/// fields contains a sequence of it, or a datatype that is given it for an element parameter. Function
/// bodies do not count: a sequence that stays inside generic code is a <c>ValueSeq</c> throughout.
///
/// A function declared in a datatype is a declaration of its own, and the type parameters of the
/// datatype are in its signature too. So the answer is for a type parameter in one declaration: a method
/// that returns a sequence of <c>T</c> does not keep <c>char</c> out of the datatype.
/// </summary>
public sealed class ElementParameters {
  private readonly HashSet<(Declaration Holder, TypeParameter Parameter)> found = [];

  /// <summary>Finds them in every declaration of the program.</summary>
  public ElementParameters(CompiledProgram program) {
    var generic = program.Declarations
      .Concat(program.Declarations.OfType<DatatypeDecl>().SelectMany(Datatypes.Functions))
      .Select(Signature).Where(s => s.Parameters.Count > 0).ToList();

    // The least fixed point: one that is found can make another one, also in a recursive datatype.
    int before;
    do {
      before = found.Count;
      foreach (var (holder, parameters, types) in generic) {
        found.UnionWith(parameters.Where(p => types.Any(type => Holds(type, p))).Select(p => (holder, p)).ToList());
      }
    } while (found.Count > before);
  }

  /// <summary>
  /// Whether a function or a datatype holds a sequence of a type parameter: one of its own, or for a
  /// function declared in a datatype also one of the datatype.
  /// </summary>
  public bool Contains(Declaration holder, TypeParameter parameter) => found.Contains((holder, parameter));

  private static (Declaration Holder, List<TypeParameter> Parameters, List<Type> Types) Signature(Declaration declaration) => declaration switch {
    Function function =>
      (function, [.. Members.TypeParametersInScope(function)], [.. function.Ins.Where(p => !p.IsGhost).Select(p => p.Type), function.ResultType]),
    DatatypeDecl datatype =>
      (datatype, datatype.TypeArgs, [.. datatype.Ctors.SelectMany(Datatypes.CompiledFields).Select(field => field.Type)]),
    _ => (declaration, [], []),
  };

  private bool Holds(Type type, TypeParameter parameter) {
    type = TypeFacts.Expand(type);
    return type switch {
      SeqType seq when IsParameter(seq.Arg, parameter) => true,
      UserDefinedType { ResolvedClass: DatatypeDecl datatype } user when datatype.TypeArgs.Zip(user.TypeArgs)
        .Any(pair => found.Contains((datatype, pair.First)) && IsParameter(pair.Second, parameter)) => true,
      _ => type.TypeArgs.Any(argument => Holds(argument, parameter)),
    };
  }

  private static bool IsParameter(Type type, TypeParameter parameter) =>
    TypeFacts.Expand(type) is UserDefinedType { ResolvedClass: TypeParameter named } && named == parameter;
}
