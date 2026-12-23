namespace DafnyDart.Model;

/// <summary>The inclusive range of a bounded newtype.</summary>
public sealed record NewtypeRange(BigInteger Low, BigInteger High) {
  /// <summary>The largest magnitude below which every integer is exact in a JavaScript number.</summary>
  public static readonly BigInteger Exact = (BigInteger.One << 53) - 1;

  /// <summary>Whether every value of the range is an exact Dart int on the web.</summary>
  public bool IsExact => -Exact <= Low && High <= Exact;

  /// <summary>
  /// Reads a constraint that bounds the variable below and above by integer literals, or returns
  /// null for a constraint of any other shape.
  /// </summary>
  public static NewtypeRange? Of(NewtypeDecl newtype) {
    if (newtype.Var == null || newtype.Constraint == null) {
      return null;
    }

    BigInteger? low = null, high = null;
    var conjuncts = Conjuncts(newtype.Constraint).ToList();
    foreach (var conjunct in conjuncts) {
      if (conjunct is not BinaryExpr comparison) {
        return null;
      }

      var (left, op, right) = (Erasure.Unwrap(comparison.E0), comparison.ResolvedOp, Erasure.Unwrap(comparison.E1));
      if (left is not IdentifierExpr) {
        (left, op, right) = (right, Flip(op), left);
      }

      if (left is not IdentifierExpr id || id.Var != newtype.Var || Literals.Integer(right) is not { } bound) {
        return null;
      }

      switch (op) {
        case BinaryExpr.ResolvedOpcode.Le when high == null: high = bound; break;
        case BinaryExpr.ResolvedOpcode.Lt when high == null: high = bound - 1; break;
        case BinaryExpr.ResolvedOpcode.Ge when low == null: low = bound; break;
        case BinaryExpr.ResolvedOpcode.Gt when low == null: low = bound + 1; break;
        default: return null;
      }
    }

    return low is { } l && high is { } h && l <= h ? new NewtypeRange(l, h) : null;
  }

  private static IEnumerable<Expression> Conjuncts(Expression expr) =>
    Erasure.Unwrap(expr) is BinaryExpr { ResolvedOp: BinaryExpr.ResolvedOpcode.And } and
      ? Conjuncts(and.E0).Concat(Conjuncts(and.E1))
      : [Erasure.Unwrap(expr)];

  private static BinaryExpr.ResolvedOpcode Flip(BinaryExpr.ResolvedOpcode op) => op switch {
    BinaryExpr.ResolvedOpcode.Lt => BinaryExpr.ResolvedOpcode.Gt,
    BinaryExpr.ResolvedOpcode.Le => BinaryExpr.ResolvedOpcode.Ge,
    BinaryExpr.ResolvedOpcode.Gt => BinaryExpr.ResolvedOpcode.Lt,
    BinaryExpr.ResolvedOpcode.Ge => BinaryExpr.ResolvedOpcode.Le,
    _ => op,
  };
}

/// <summary>Reads literals out of resolved expressions.</summary>
public static class Literals {
  /// <summary>The value of an integer literal, with a minus sign in front of it if there is one, or null.</summary>
  public static BigInteger? Integer(Expression expr) => Erasure.Unwrap(expr) switch {
    LiteralExpr { Value: BigInteger value } => value,
    NegationExpression negation when Erasure.Unwrap(negation.E) is LiteralExpr { Value: BigInteger value } => -value,
    _ => null,
  };
}
