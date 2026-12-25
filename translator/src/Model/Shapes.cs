using ResolvedOp = Microsoft.Dafny.BinaryExpr.ResolvedOpcode;

namespace DafnyDart.Model;

/// <summary>
/// A comprehension whose one variable is drawn from a collection: <c>x &lt;- c</c>, and for a set
/// comprehension the condition after <c>|</c>.
/// </summary>
/// <param name="Variable">The bound variable.</param>
/// <param name="Source">The sequence, set or map it is drawn from.</param>
/// <param name="Conditions">What else the range says, to be joined by <c>&amp;&amp;</c>.</param>
public sealed record CollectionRange(BoundVar Variable, Expression Source, IReadOnlyList<Expression> Conditions) {
  /// <summary>
  /// Reads the range of a comprehension, or returns null when it has another shape. To Dafny a lambda is a
  /// comprehension with its precondition as the range, but it draws its parameter from nothing.
  /// </summary>
  public static CollectionRange? Of(ComprehensionExpr comprehension) {
    if (comprehension is LambdaExpr || comprehension.BoundVars.Count != 1 || comprehension.Range == null) {
      return null;
    }

    // Dafny turns `x <- c | P` into the range `x in c && P`, so the membership is leftmost.
    var variable = comprehension.BoundVars[0];
    var conditions = new List<Expression>();
    var first = Erasure.Unwrap(comprehension.Range);
    while (first is BinaryExpr { ResolvedOp: BinaryExpr.ResolvedOpcode.And } and) {
      conditions.Insert(0, and.E1);
      first = Erasure.Unwrap(and.E0);
    }

    return first is BinaryExpr {
      ResolvedOp: BinaryExpr.ResolvedOpcode.InSeq or BinaryExpr.ResolvedOpcode.InSet or BinaryExpr.ResolvedOpcode.InMap,
    } membership
      && Erasure.Unwrap(membership.E0) is IdentifierExpr id && id.Var == variable
      && !Mentions(membership.E1, variable)
      ? new CollectionRange(variable, membership.E1, conditions)
      : null;
  }

  /// <summary>The type of what the source holds; for a map, its keys.</summary>
  public Type ElementType => Source.Type.NormalizeExpand() switch {
    MapType map => map.Domain,
    CollectionType collection => collection.Arg,
    var other => throw new RefusalException(Source.Origin, "quantifier", $"'{other}' is not a collection"),
  };

  /// <summary>
  /// Whether the variable was given a type with fewer values than the source has, which would make
  /// the type a condition that the Dart does not test.
  /// </summary>
  public bool IsNarrowed =>
    !Variable.Type.Equals(ElementType, keepConstraints: true) && TypeFacts.ContainsNat(Variable.Type);

  private static bool Mentions(Expression expr, IVariable variable) =>
    expr.DescendantsAndSelf.Any(e => e is IdentifierExpr id && id.Var == variable);
}

/// <summary>A test whether a collection is empty: a comparison of its length with 0 or 1, or the negation of one.</summary>
/// <param name="Collection">The sequence, set or map whose length is compared.</param>
/// <param name="IsEmpty">Whether the test holds for the empty collection, and not for all the others.</param>
public sealed record EmptinessTest(Expression Collection, bool IsEmpty) {
  /// <summary>Reads an emptiness test, or returns null for any other expression.</summary>
  public static EmptinessTest? Of(Expression expr, Erasure erasure) {
    expr = erasure.Strip(expr);
    if (expr is UnaryOpExpr { ResolvedOp: UnaryOpExpr.ResolvedOpcode.BoolNot } not) {
      return Of(not.E, erasure) is { } negated ? negated with { IsEmpty = !negated.IsEmpty } : null;
    }

    if (expr is not BinaryExpr e) {
      return null;
    }

    var (left, op, right) = (erasure.Strip(e.E0), e.ResolvedOp, erasure.Strip(e.E1));
    if (IsCardinality(right)) {
      (left, right) = (right, left);
      op = op switch {
        ResolvedOp.Lt => ResolvedOp.Gt,
        ResolvedOp.Le => ResolvedOp.Ge,
        ResolvedOp.Gt => ResolvedOp.Lt,
        ResolvedOp.Ge => ResolvedOp.Le,
        _ => op,
      };
    }

    if (left is not UnaryOpExpr length || !IsCardinality(left) || Literals.Integer(right) is not { } bound) {
      return null;
    }

    bool? isEmpty = op switch {
      ResolvedOp.EqCommon or ResolvedOp.Le when bound.IsZero => true,
      ResolvedOp.NeqCommon or ResolvedOp.Gt when bound.IsZero => false,
      ResolvedOp.Lt when bound.IsOne => true,
      ResolvedOp.Ge when bound.IsOne => false,
      _ => null,
    };
    return isEmpty is { } answer ? new EmptinessTest(length.E, answer) : null;
  }

  /// <summary>Whether a stripped expression is the length of a collection.</summary>
  public static bool IsCardinality(Expression expr) => expr is UnaryOpExpr { Op: UnaryOpExpr.Opcode.Cardinality };
}
