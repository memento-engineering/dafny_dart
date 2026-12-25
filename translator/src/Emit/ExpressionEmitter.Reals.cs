using DafnyDart.Model;
using ResolvedOp = Microsoft.Dafny.BinaryExpr.ResolvedOpcode;

namespace DafnyDart.Emit;

// A real is a Rational, an exact fraction, and has only this one form; see "Reals" in docs/subset.md.
public sealed partial class ExpressionEmitter {
  /// <summary>
  /// A literal, arithmetic or a conversion of type real, or null for an expression that is not made of these.
  /// </summary>
  private DartExpr? Real(Expression expr) {
    if (!TypeFacts.IsReal(expr.Type)) {
      return null;
    }

    if (Literals.Real(expr) is { } literal) {
      return DartExpr.Primary(
        $"{types.Runtime("Rational")}({BigLiteral(literal.Numerator)}, {BigLiteral(literal.Denominator)})");
    }

    return expr switch {
      ConversionExpr conversion when TypeFacts.IsReal(conversion.E.Type) => Value(conversion.E),
      ConversionExpr conversion when TypeFacts.Newtype(conversion.E.Type) != null || TypeFacts.IsChar(conversion.E.Type) =>
        DartExpr.Primary($"{types.Runtime("Rational")}.fromInt({Native(conversion.E).Text})"),
      ConversionExpr conversion =>
        DartExpr.Primary($"{types.Runtime("Rational")}.fromBigInt({Value(conversion.E).Text})"),
      NegationExpression negation => DartExpr.Unary("-", Value(negation.E)),
      BinaryExpr { ResolvedOp: ResolvedOp.Add } sum => Operator(sum, "+", Emit.Binding.Additive),
      BinaryExpr { ResolvedOp: ResolvedOp.Sub } difference => Operator(difference, "-", Emit.Binding.Additive),
      BinaryExpr { ResolvedOp: ResolvedOp.Mul } product => Operator(product, "*", Emit.Binding.Multiplicative),
      BinaryExpr { ResolvedOp: ResolvedOp.Div } quotient => Operator(quotient, "/", Emit.Binding.Multiplicative),
      _ => null,
    };
  }

  private DartExpr Operator(BinaryExpr e, string op, Binding binds) =>
    DartExpr.Binary(Value(e.E0), op, Value(e.E1), binds);
}
