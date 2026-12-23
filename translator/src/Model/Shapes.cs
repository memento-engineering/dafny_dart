namespace DafnyDart.Model;

/// <summary>
/// A comprehension whose one variable is drawn from a collection: <c>x &lt;- c</c>, and for a set
/// comprehension the condition after <c>|</c>.
/// </summary>
/// <param name="Variable">The bound variable.</param>
/// <param name="Source">The sequence, set or map it is drawn from.</param>
/// <param name="Conditions">What else the range says, to be joined by <c>&amp;&amp;</c>.</param>
public sealed record CollectionRange(BoundVar Variable, Expression Source, IReadOnlyList<Expression> Conditions) {
  /// <summary>Reads the range of a comprehension, or returns null when it has another shape.</summary>
  public static CollectionRange? Of(ComprehensionExpr comprehension) {
    if (comprehension.BoundVars.Count != 1 || comprehension.Range == null) {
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
