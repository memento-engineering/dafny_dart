namespace DafnyDart.Model;

/// <summary>What the checker and the emitter ask about the default values of parameters and fields.</summary>
public static class Constants {
  /// <summary>
  /// Whether an expression has a Dart constant: a bool, a string, a literal of a bounded newtype, an
  /// enum value, or a constructor call of such values whose type arguments are closed.
  /// </summary>
  public static bool IsConstant(Expression expr) {
    expr = Erasure.Unwrap(expr);
    if (TypeFacts.Newtype(expr.Type) != null) {
      return Literals.Integer(expr) != null;
    }

    return expr switch {
      StringLiteralExpr or LiteralExpr { Value: bool } => true,
      DatatypeValue { Ctor: { EnclosingDatatype: IndDatatypeDecl and not TupleTypeDecl } ctor } value =>
        IsClosed(value.Type) && Erasure.CompiledArguments(ctor.Formals, value.Arguments).All(IsConstant),
      _ => false,
    };
  }

  /// <summary>Whether a type names no type parameter.</summary>
  public static bool IsClosed(Type type) {
    var parameters = new HashSet<TypeParameter>();
    type.NormalizeExpand().AddFreeTypeParameters(parameters);
    return parameters.Count == 0;
  }
}
