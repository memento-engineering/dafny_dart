namespace DafnyDart.Model;

/// <summary>
/// The compiled part of one function body: which variables the compiled code uses, and each
/// expression without the syntax and the proof steps that leave no trace in the Dart.
///
/// The checker and the emitter both look at an expression only after <see cref="Strip"/>, so they
/// see the same tree.
/// </summary>
public sealed class Erasure {
  private readonly HashSet<IVariable> used = [];

  /// <summary>Works out which variables the compiled part of <paramref name="body"/> uses.</summary>
  public Erasure(Expression body) => Use(body);

  /// <summary>Reads the body of a function, and whether the function becomes a loop.</summary>
  public Erasure(Function function) : this(function.Body!) {
    var compiled = Compiled(function.Body!).ToList();
    // The calls of the function that are left in the Dart.
    var calls = compiled.OfType<FunctionCallExpr>().Where(call => call.Function == function).ToList();
    Loop = Loop.Of(function, compiled, calls, this);
    IsRecursive = Loop == null && calls.Count > 0;
  }

  /// <summary>The loop that the function becomes, or null.</summary>
  public Loop? Loop { get; }

  /// <summary>Whether the Dart function calls itself.</summary>
  public bool IsRecursive { get; }

  /// <summary>Whether compiled code reads the variable. A use inside a dropped let does not count.</summary>
  public bool IsUsed(IVariable variable) => used.Contains(variable);

  /// <summary>Whether a let binds nothing that compiled code uses, so that only its body is left.</summary>
  public bool IsDropped(LetExpr let) => let.LHSs.All(IsDropped);

  /// <summary>Whether one pattern of a let binds nothing that compiled code uses.</summary>
  public bool IsDropped(CasePattern<BoundVar> pattern) => pattern.Vars.All(v => v.IsGhost || !IsUsed(v));

  /// <summary>
  /// The expression that is compiled: without parentheses, name resolution sugar, erased statements
  /// and dropped lets. A <see cref="NegationExpression"/> stays, because a minus sign is part of a
  /// literal. Sugar that is not listed here stays too, and the checker refuses it by default.
  /// </summary>
  public Expression Strip(Expression expr) {
    while (true) {
      var next = Unwrap(expr);
      next = next switch {
        StmtExpr stmt when IsErased(stmt.S) => stmt.E,
        LetExpr { Exact: true } let when IsDropped(let) => let.Body,
        LetExpr { Exact: false } let when let.BoundVars.All(v => v.IsGhost) => let.Body,
        _ => next,
      };
      if (ReferenceEquals(next, expr)) {
        return expr;
      }

      expr = next;
    }
  }

  /// <summary>
  /// Whether an expression in statement position becomes statements and not one expression; see "if,
  /// let and the shape of a body" in docs/subset.md.
  /// </summary>
  public bool NeedsStatements(Expression expr) => Strip(expr) switch {
    LetExpr => true,
    ITEExpr conditional => !IsPlain(conditional.Thn) || !IsPlain(conditional.Els),
    NestedMatchExpr match => match.Cases.Any(c => NeedsStatements(c.Body)),
    var other => IsStep(other),
  };

  private bool IsPlain(Expression expr) => Strip(expr) is not (LetExpr or ITEExpr or NestedMatchExpr) and var e && !IsStep(e);

  // A tail call of a loop, alone or with an operand that the loop collects.
  private bool IsStep(Expression expr) => Loop != null && (Loop.IsCall(expr) || Loop.Split(expr) != null);

  /// <summary>
  /// The compiled expressions directly below a stripped expression. Of a let these are the values of
  /// the patterns that are not dropped, and the body. They are not stripped themselves.
  /// </summary>
  public IEnumerable<Expression> Children(Expression stripped) => stripped is LetExpr let
    ? let.LHSs.Zip(let.RHSs).Where(pair => !IsDropped(pair.First)).Select(pair => pair.Second).Append(let.Body)
    : CompiledChildren(stripped);

  /// <summary>The expression and every compiled expression below it, each one stripped, from the top down.</summary>
  public IEnumerable<Expression> Compiled(Expression expr) {
    var stripped = Strip(expr);
    return Children(stripped).SelectMany(Compiled).Prepend(stripped);
  }

  /// <summary>Removes parentheses and the sugar that resolution replaced by another expression.</summary>
  public static Expression Unwrap(Expression expr) {
    while (true) {
      var next = expr switch {
        ParensExpression parens => parens.ResolvedExpression ?? parens.E,
        // An argument that the call left out stands for the default value of its parameter.
        NameSegment or ExprDotName or ApplySuffix or ChainingExpression or DefaultValueExpression =>
          ((ConcreteSyntaxExpression)expr).ResolvedExpression,
        _ => expr,
      };
      if (next == null || ReferenceEquals(next, expr)) {
        return expr;
      }

      expr = next;
    }
  }

  /// <summary>
  /// Whether a statement in front of an expression is only a proof step. An <c>assume</c> and an
  /// <c>expect</c> are not: the first skips a proof, the second runs.
  /// </summary>
  public static bool IsErased(Statement statement) => statement switch {
    AssertStmt or CalcStmt or HideRevealStmt => true,
    BlockByProofStmt byProof => IsErased(byProof.Body),
    ForallStmt or CallStmt or AssignStatement => statement.IsGhost,
    _ => false,
  };

  /// <summary>
  /// The compiled expressions directly below a stripped expression. A node kind that is missing here
  /// falls back to all its subexpressions, which can only make a variable count as used.
  /// </summary>
  private static IEnumerable<Expression> CompiledChildren(Expression expr) => expr switch {
    NegationExpression e => [e.E],
    FunctionCallExpr e when Members.Receiver(e) is { } receiver => [receiver, .. CompiledArguments(e.Function.Ins, e.Args)],
    FunctionCallExpr e => CompiledArguments(e.Function.Ins, e.Args),
    DatatypeValue e => CompiledArguments(e.Ctor!.Formals, e.Arguments),
    ITEExpr e => [e.Test, e.Thn, e.Els],
    NestedMatchExpr e => [e.Source, .. e.Cases.Select(c => c.Body)],
    // The one constructor of a datatype needs no test, so nothing is left of the operand.
    MemberSelectExpr { Member: DatatypeDiscriminator } e
      when Datatypes.IsRecord(Datatypes.TestedBy(e).EnclosingDatatype!) => [],
    MemberSelectExpr { Member: Function function } e => Members.Receiver(e, function) is { } receiver ? [receiver] : [],
    ApplyExpr e => [e.Function, .. e.Args],
    // The precondition of a lambda leaves nothing, so what only it reads is not used.
    LambdaExpr e => [e.Body],
    // The membership `x in c` that draws the variable is not a use of it.
    ComprehensionExpr e when CollectionRange.Of(e) is { } range => [range.Source, .. range.Conditions, e.Term],
    ComprehensionExpr e => e.Range == null ? [e.Term] : [e.Range, e.Term],
    _ => expr.SubExpressions,
  };

  /// <summary>The arguments of the parameters or fields that are not ghost.</summary>
  public static IEnumerable<Expression> CompiledArguments(List<Formal> formals, List<Expression> arguments) =>
    formals.Zip(arguments).Where(pair => !pair.First.IsGhost).Select(pair => pair.Second);

  private void Use(Expression expr) {
    expr = Unwrap(expr);
    switch (expr) {
      case StmtExpr stmt:
        Use(stmt.E);
        break;
      case IdentifierExpr id:
        used.Add(id.Var);
        break;
      case LetExpr { Exact: true } let:
        // The body first: a right-hand side counts only when the body needs its variables.
        Use(let.Body);
        foreach (var (pattern, value) in let.LHSs.Zip(let.RHSs)) {
          if (!IsDropped(pattern)) {
            Use(value);
          }
        }

        break;
      default:
        foreach (var child in CompiledChildren(expr)) {
          Use(child);
        }

        break;
    }
  }
}
