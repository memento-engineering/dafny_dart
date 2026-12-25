namespace DafnyDart.Model;

/// <summary>
/// How the loop of a function collects the operands around its recursive calls; see "Accumulators" in
/// docs/subset.md. In the comments, <c>E</c> is such an operand and <c>B</c> a branch without a call.
/// </summary>
public enum Accumulation {
  /// <summary>Every recursive call is a plain tail call, and nothing is collected.</summary>
  None,
  /// <summary><c>E + F(...)</c> or <c>F(...) + E</c> on integers.</summary>
  Sum,
  /// <summary><c>F(...) - E</c> on integers.</summary>
  Difference,
  /// <summary><c>E * F(...)</c> or <c>F(...) * E</c> on integers.</summary>
  Product,
  /// <summary><c>E + F(...)</c> on sequences or strings.</summary>
  Append,
  /// <summary><c>F(...) + E</c> on sequences or strings.</summary>
  Prepend,
}

/// <summary>
/// A function whose recursive calls become a loop. Dafny's resolver decides which calls are tail
/// calls, and this takes its verdict; it only leaves out the forms that stay recursive in Dart.
/// </summary>
public sealed record Loop(Function Function, Accumulation Accumulation) {
  /// <summary>Whether the loop needs a variable for what it collects.</summary>
  public bool HasAccumulator => Accumulation != Accumulation.None;

  /// <summary>
  /// The loop of a function, or null when it stays as it is. <paramref name="calls"/> are the compiled
  /// calls of the function in its own body, and <paramref name="strip"/> is <see cref="Erasure.Strip"/>.
  /// </summary>
  public static Loop? Of(Function function, IReadOnlyList<FunctionCallExpr> calls, System.Func<Expression, Expression> strip) =>
    AccumulationOf(function) is { } accumulation && calls.All(call => HasOwnTypeArguments(call) && IsOnThis(call, strip))
      ? new Loop(function, accumulation)
      : null;

  private static Accumulation? AccumulationOf(Function function) {
    // The loop adds in another order than the recursion. That is exact for BigInt and not for a
    // bounded newtype, whose range Dafny proved only for the sums of the recursion.
    var isBigInt = TypeFacts.IsBigInt(function.ResultType);
    var isSequence = function.ResultType.NormalizeExpand() is SeqType;
    return function.TailRecursion switch {
      Function.TailStatus.TailRecursive => Accumulation.None,
      Function.TailStatus.Accumulate_Add when isBigInt => Accumulation.Sum,
      Function.TailStatus.AccumulateRight_Sub when isBigInt => Accumulation.Difference,
      Function.TailStatus.Accumulate_Mul when isBigInt => Accumulation.Product,
      Function.TailStatus.AccumulateLeft_Concat when isSequence => Accumulation.Append,
      Function.TailStatus.AccumulateRight_Concat when isSequence => Accumulation.Prepend,
      _ => null,
    };
  }

  // A loop runs with one set of type arguments, so a call at others needs a Dart call.
  private static bool HasOwnTypeArguments(FunctionCallExpr call) =>
    Members.TypeArguments(call).Zip(Members.TypeParameters(call.Function))
      .All(pair => pair.First.NormalizeExpand().AsTypeParameter == pair.Second);

  // A loop assigns the parameters and cannot assign `this`. Dafny's verdict does not look at the receiver.
  private static bool IsOnThis(FunctionCallExpr call, System.Func<Expression, Expression> strip) =>
    Members.Receiver(call) is not { } receiver || strip(receiver) is ThisExpr;

  /// <summary>Whether an expression is a call of the function to itself.</summary>
  public bool IsCall(Expression expr) => expr is FunctionCallExpr call && call.Function == Function;

  /// <summary>
  /// Splits an operator around a recursive call into the operand that is collected and the one that
  /// leads to the call, or returns null for any other expression.
  /// </summary>
  public (Expression Collected, Expression Tail)? Split(Expression expr) =>
    HasAccumulator && expr is BinaryExpr binary
      ? binary.AccumulatesForTailRecursion switch {
        BinaryExpr.AccumulationOperand.Left => (binary.E0, binary.E1),
        BinaryExpr.AccumulationOperand.Right => (binary.E1, binary.E0),
        _ => null,
      }
      : null;
}
