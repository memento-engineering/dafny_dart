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
  /// <summary><c>E + F(...)</c> on sets.</summary>
  Union,
  /// <summary><c>F(...) - E</c> on sets.</summary>
  Without,
}

/// <summary>
/// A function whose recursive calls become a loop. Dafny's resolver decides which calls are tail
/// calls, and this takes its verdict; it only leaves out the forms that stay recursive in Dart.
/// </summary>
public sealed record Loop(Function Function, Accumulation Accumulation) {
  /// <summary>Whether the loop needs a variable for what it collects.</summary>
  public bool HasAccumulator => Accumulation != Accumulation.None;

  /// <summary>
  /// The loop of a function, or null when it stays as it is. <paramref name="compiled"/> are the compiled
  /// expressions of its body, and <paramref name="calls"/> the calls of the function among them.
  /// </summary>
  public static Loop? Of(Function function, IReadOnlyList<Expression> compiled, IReadOnlyList<FunctionCallExpr> calls,
      Erasure erasure) =>
    AccumulationOf(function, compiled) is { } accumulation && calls.All(call => HasOwnTypeArguments(call) && IsOnThis(call, erasure))
        && !LambdaNeedsRecursion(function, compiled, calls, erasure)
      ? new Loop(function, accumulation)
      : null;

  private static Accumulation? AccumulationOf(Function function, IReadOnlyList<Expression> compiled) {
    // The loop adds in another order than the recursion. That is exact for BigInt and not for a
    // bounded newtype, whose range Dafny proved only for the sums of the recursion.
    var isBigInt = TypeFacts.IsBigInt(function.ResultType);
    var isSequence = function.ResultType.NormalizeExpand() is SeqType;
    var isSet = function.ResultType.NormalizeExpand() is SetType;
    return function.TailRecursion switch {
      Function.TailStatus.TailRecursive => Accumulation.None,
      Function.TailStatus.Accumulate_Add when isBigInt => Accumulation.Sum,
      Function.TailStatus.AccumulateRight_Sub when isBigInt => Accumulation.Difference,
      Function.TailStatus.Accumulate_Mul when isBigInt => Accumulation.Product,
      Function.TailStatus.AccumulateLeft_Concat when isSequence => Accumulation.Append,
      Function.TailStatus.AccumulateRight_Concat when isSequence => Accumulation.Prepend,
      Function.TailStatus.Accumulate_SetUnion when isSet && IsCallOnTheRight(compiled) => Accumulation.Union,
      Function.TailStatus.AccumulateRight_SetDifference when isSet => Accumulation.Without,
      _ => null,
    };
  }

  // Whether every union that Dafny marks has the call on its right. Dafny's verdict does not say the side.
  // With the call on the left, a loop that keeps the order of the elements would add the whole accumulator
  // again at every step.
  private static bool IsCallOnTheRight(IReadOnlyList<Expression> compiled) =>
    !compiled.OfType<BinaryExpr>()
      .Any(binary => binary.AccumulatesForTailRecursion == BinaryExpr.AccumulationOperand.Right);

  // A loop runs with one set of type arguments, so a call at others needs a Dart call.
  private static bool HasOwnTypeArguments(FunctionCallExpr call) =>
    Members.TypeArguments(call).Zip(Members.TypeParameters(call.Function))
      .All(pair => pair.First.NormalizeExpand().AsTypeParameter == pair.Second);

  // A loop assigns the parameters and cannot assign `this`. Dafny's verdict does not look at the receiver.
  private static bool IsOnThis(FunctionCallExpr call, Erasure erasure) =>
    Members.Receiver(call) is not { } receiver || erasure.Strip(receiver) is ThisExpr;

  // A Dart closure captures a variable and not its value, so a lambda that is kept past its step would
  // read what a later step assigned. The rule is the same for every form of loop, so a sequence that a
  // for-in loop would walk counts as well. A call inside a lambda is no step of the loop around it.
  private static bool LambdaNeedsRecursion(Function function, IReadOnlyList<Expression> compiled,
      IReadOnlyList<FunctionCallExpr> calls, Erasure erasure) {
    var reassigned = calls.SelectMany(call => function.Ins.Zip(call.Args))
      .Where(pair => !pair.First.IsGhost && IsReassigned(pair.First, pair.Second, erasure))
      .Select(pair => (IVariable)pair.First).ToHashSet();
    return compiled.OfType<LambdaExpr>().SelectMany(lambda => erasure.Compiled(lambda.Body)).Any(expr =>
      expr is IdentifierExpr id && reassigned.Contains(id.Var)
      || expr is FunctionCallExpr call && call.Function == function);
  }

  /// <summary>Whether a recursive call passes anything but the parameter itself in the place of a parameter.</summary>
  public static bool IsReassigned(Formal parameter, Expression argument, Erasure erasure) =>
    !(erasure.Strip(argument) is IdentifierExpr id && id.Var == parameter);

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

/// <summary>
/// A loop that only reads the first element of a sequence parameter and passes on the rest, so that
/// it is written as <c>for (final item in s)</c>; see "A walk over a sequence" in docs/subset.md. In
/// the comments, <c>s</c> is the parameter.
///
/// The body is an <c>if</c> on whether <c>s</c> is empty. The empty branch neither calls the function
/// nor mentions <c>s</c>. The other one uses <c>s</c> only as <c>s[0]</c>, and as <c>s[1..]</c> in the
/// place of <c>s</c> in a recursive call. The name of the loop variable is free, and Dart's analyzer
/// has nothing to report once <c>s[0]</c> is a variable. Only compiled code counts.
/// </summary>
public sealed record Walk {
  /// <summary>The Dart name of the loop variable.</summary>
  public const string Element = "item";

  private readonly Erasure erasure;

  private Walk(Formal over, bool readsElement, Expression step, Expression atEnd, Erasure erasure) {
    Over = over;
    ReadsElement = readsElement;
    Step = step;
    AtEnd = atEnd;
    this.erasure = erasure;
  }

  /// <summary>The sequence parameter that the loop walks.</summary>
  public Formal Over { get; }

  /// <summary>Whether the compiled code of a step reads the element.</summary>
  public bool ReadsElement { get; }

  /// <summary>The branch for a sequence that is not empty: what the loop does for one element.</summary>
  public Expression Step { get; }

  /// <summary>The branch for the empty sequence: what follows the last element.</summary>
  public Expression AtEnd { get; }

  /// <summary>Whether an expression is <c>s[0]</c>.</summary>
  public bool IsElement(Expression expr) => IsFirst(expr, Over, erasure);

  /// <summary>Whether an expression is the first element of the sequence that a variable holds.</summary>
  public static bool IsFirst(Expression expr, IVariable sequence, Erasure erasure) =>
    erasure.Strip(expr) is SeqSelectExpr { SelectOne: true, E0: { } index } select
    && IsVariable(select.Seq, sequence, erasure)
    && Literals.Integer(erasure.Strip(index)) is { IsZero: true };

  /// <summary>The walk that a loop is, or null when it keeps the while form.</summary>
  public static Walk? Of(Loop loop, Erasure erasure, CompiledProgram program, NameTable names) {
    if (erasure.Strip(loop.Function.Body!) is not ITEExpr choice
        || EmptinessTest.Of(choice.Test, erasure) is not { } test
        || erasure.Strip(test.Collection) is not IdentifierExpr { Var: Formal { IsGhost: false } over }
        || over.Type.NormalizeExpand() is not SeqType || TypeFacts.IsString(over.Type)) {
      return null;
    }

    var (atEnd, step) = test.IsEmpty ? (choice.Thn, choice.Els) : (choice.Els, choice.Thn);
    return !erasure.Compiled(atEnd).Any(e => loop.IsCall(e) || IsVariable(e, over, erasure))
      && OnlyWalks(step, loop, over, erasure)
      && IsNameFree(loop.Function, erasure, names)
      && !new KnownConstructors(program, erasure, over).HasReport(step)
      ? new Walk(over, erasure.Compiled(step).Any(e => IsFirst(e, over, erasure)), step, atEnd, erasure)
      : null;
  }

  // Whether every use of the sequence is its first element, or its rest in the place of the sequence
  // in a recursive call, and every recursive call passes that rest.
  private static bool OnlyWalks(Expression expr, Loop loop, Formal over, Erasure erasure) {
    expr = erasure.Strip(expr);
    if (IsFirst(expr, over, erasure)) {
      return true;
    }

    if (IsVariable(expr, over, erasure)) {
      return false;
    }

    if (expr is not FunctionCallExpr call || !loop.IsCall(call)) {
      return erasure.Children(expr).All(child => OnlyWalks(child, loop, over, erasure));
    }

    return call.Function.Ins.Zip(call.Args).Where(pair => !pair.First.IsGhost).All(pair => pair.First == over
      ? IsRest(pair.Second, over, erasure)
      : OnlyWalks(pair.Second, loop, over, erasure));
  }

  private static bool IsRest(Expression expr, IVariable sequence, Erasure erasure) =>
    erasure.Strip(expr) is SeqSelectExpr { SelectOne: false, E0: { } start, E1: null } select
    && IsVariable(select.Seq, sequence, erasure)
    && Literals.Integer(erasure.Strip(start)) is { IsOne: true };

  private static bool IsVariable(Expression expr, IVariable variable, Erasure erasure) =>
    erasure.Strip(expr) is IdentifierExpr id && id.Var == variable;

  // A variable takes the name also when nothing reads it and the Dart writes `_` for it.
  private static bool IsNameFree(Function function, Erasure erasure, NameTable names) =>
    !names.IsTopLevel(Element)
    && Members.TypeParametersInScope(function).All(parameter => names.Of(parameter) != Element)
    && function.Ins.Concat(erasure.Compiled(function.Body!).SelectMany(e => Bound(e, erasure)))
      .All(variable => variable.IsGhost || names.Local(variable) != Element);

  // The variables that a stripped expression itself binds.
  private static IEnumerable<IVariable> Bound(Expression expr, Erasure erasure) => expr switch {
    LetExpr let => let.LHSs.Where(pattern => !erasure.IsDropped(pattern)).SelectMany(pattern => pattern.Vars),
    ComprehensionExpr comprehension => comprehension.BoundVars,
    NestedMatchExpr match => match.Cases.SelectMany(c => Bound(c.Pat)),
    _ => [],
  };

  private static IEnumerable<IVariable> Bound(ExtendedPattern pattern) => pattern switch {
    DisjunctivePattern either => either.Alternatives.SelectMany(Bound),
    IdPattern { Ctor: { } ctor, Arguments: { } arguments } =>
      ctor.Formals.Zip(arguments).Where(pair => !pair.First.IsGhost).SelectMany(pair => Bound(pair.Second)),
    IdPattern { BoundVar: { } variable } => [variable],
    _ => [],
  };
}
