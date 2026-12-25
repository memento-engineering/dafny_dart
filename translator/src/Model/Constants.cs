namespace DafnyDart.Model;

/// <summary>What the checker and the emitter ask about the default values of parameters and fields.</summary>
public static class Constants {
  /// <summary>
  /// Whether an expression has a Dart constant: a bool, a string, a literal of a bounded newtype, an
  /// enum value, an empty sequence, set or map whose type is closed, or a constructor call of such
  /// values whose type arguments are closed. With <paramref name="codePoints"/> a string is a
  /// <c>ValueString</c>, which has no Dart constant, so nothing of type string is one, however the
  /// Dafny writes it.
  /// </summary>
  public static bool IsConstant(Expression expr, bool codePoints) {
    expr = Erasure.Unwrap(expr);
    if (codePoints && TypeFacts.IsString(expr.Type)) {
      return false;
    }

    if (TypeFacts.Newtype(expr.Type) != null) {
      return Literals.Integer(expr) != null;
    }

    return expr switch {
      StringLiteralExpr or LiteralExpr { Value: bool } => true,
      DatatypeValue { Ctor: { EnclosingDatatype: IndDatatypeDecl and not TupleTypeDecl } ctor } value =>
        IsClosed(value.Type) && Erasure.CompiledArguments(ctor.Formals, value.Arguments)
          .All(argument => IsConstant(argument, codePoints)),
      // Dafny resolves an empty display against the place it stands in, so its own type is the
      // declared one, with the type arguments of the call when it is inside a constructor call.
      SeqDisplayExpr { Elements.Count: 0 } or SetDisplayExpr { Elements.Count: 0 }
        or MapDisplayExpr { Elements.Count: 0 } => IsClosed(expr.Type),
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
