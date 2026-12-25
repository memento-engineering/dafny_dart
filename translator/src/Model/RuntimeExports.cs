namespace DafnyDart.Model;

/// <summary>Works out which types of the runtime package the library exports again.</summary>
public static class RuntimeExports {
  /// <summary>
  /// The names among <c>Rational</c>, <c>ValueMap</c>, <c>ValueSeq</c> and <c>ValueSet</c> that a
  /// public signature uses, in this order: the types of public functions, of the fields of public
  /// datatypes and of public synonyms, seen through type arguments, tuples and synonyms.
  /// </summary>
  public static IReadOnlyList<string> Of(CompiledProgram program) {
    var used = new SortedSet<string>(System.StringComparer.Ordinal);
    foreach (var type in program.Declarations.Where(program.IsPublic).SelectMany(Signature)) {
      Collect(type, used);
    }

    return [.. used];
  }

  private static IEnumerable<Type> Signature(Declaration declaration) => declaration switch {
    Function function => function.Ins.Where(p => !p.IsGhost).Select(p => p.Type).Append(function.ResultType),
    DatatypeDecl datatype => datatype.Ctors.SelectMany(Datatypes.CompiledFields).Select(field => field.Type),
    TypeSynonymDecl synonym => [synonym.Rhs],
    _ => [],
  };

  private static void Collect(Type type, SortedSet<string> used) {
    type = type.Normalize();
    if (type is UserDefinedType user && !TypeFacts.IsNat(user.ResolvedClass)) {
      if (TypeFacts.StandsFor(user) is { } meant) {
        Collect(meant, used);
      } else if (user.ResolvedClass is TypeSynonymDecl synonym) {
        Collect(synonym.Rhs, used);
      }
    }

    var name = type switch {
      RealType => "Rational",
      SeqType when !TypeFacts.IsString(type) => "ValueSeq",
      SetType => "ValueSet",
      MapType => "ValueMap",
      _ => null,
    };
    if (name != null) {
      used.Add(name);
    }

    type.TypeArgs.ForEach(argument => Collect(argument, used));
  }
}
