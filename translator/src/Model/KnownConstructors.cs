using System.Collections.Immutable;
using ResolvedOp = Microsoft.Dafny.BinaryExpr.ResolvedOpcode;

namespace DafnyDart.Model;

/// <summary>A variable that Dart knows to hold a value of one constructor.</summary>
public sealed record KnownConstructor(IVariable Variable, DatatypeCtor Constructor);

/// <summary>
/// What Dart learns from a condition. Null stands for an outcome that cannot happen, so a condition
/// that is always true has a null <paramref name="WhenFalse"/>.
/// </summary>
public sealed record Learned(ImmutableHashSet<KnownConstructor>? WhenTrue, ImmutableHashSet<KnownConstructor>? WhenFalse);

/// <summary>
/// Follows Dart's type promotion. After <c>option is Some&lt;T&gt;</c> Dart gives the variable the type
/// <c>Some&lt;T&gt;</c>, and from there on a <c>None()</c> case is dead code and a switch statement over the
/// variable no longer counts as exhaustive. The same holds for an expression whose Dart type is the
/// class of one constructor from the start, such as <c>Some&lt;T&gt;(x)</c>.
/// </summary>
public sealed class KnownConstructors {
  private static readonly ImmutableHashSet<KnownConstructor> Nothing = [];

  private readonly Erasure erasure;
  private readonly IVariable? walked;
  private readonly Dictionary<IVariable, Learned> conditions = [];
  private ImmutableHashSet<KnownConstructor> known = Nothing;

  /// <summary>
  /// Creates the tracker for one function body. With <paramref name="walked"/>, a sequence parameter,
  /// it follows a loop over that sequence, where the first element is a variable. The parameter stands
  /// for that variable: a sequence has no constructor of its own, and a walk uses it in no other way.
  /// </summary>
  public KnownConstructors(Erasure erasure, IVariable? walked = null) {
    this.erasure = erasure;
    this.walked = walked;
  }

  // The variable that Dart may promote for an expression, or null when it is none.
  private IVariable? VariableOf(Expression expr) =>
    walked != null && Walk.IsFirst(expr, walked, erasure) ? walked : (erasure.Strip(expr) as IdentifierExpr)?.Var;

  /// <summary>Runs <paramref name="visit"/> where <paramref name="learned"/> holds as well.</summary>
  public void With(ImmutableHashSet<KnownConstructor>? learned, System.Action visit) => With<object?>(learned, () => {
    visit();
    return null;
  });

  private T With<T>(ImmutableHashSet<KnownConstructor>? learned, System.Func<T> compute) {
    var before = known;
    known = known.Union(learned ?? Nothing);
    var result = compute();
    known = before;
    return result;
  }

  /// <summary>Remembers the condition that a boolean variable stands for, as Dart does.</summary>
  public void Bind(IVariable variable, Expression value) {
    if (variable.Type.IsBoolType) {
      conditions[variable] = From(value);
    }
  }

  /// <summary>What Dart learns from a condition.</summary>
  public Learned From(Expression condition) {
    condition = erasure.Strip(condition);
    switch (condition) {
      case LiteralExpr { Value: bool value }:
        return Constant(value);
      case IdentifierExpr id when conditions.TryGetValue(id.Var, out var bound):
        return bound;
      case UnaryOpExpr { ResolvedOp: UnaryOpExpr.ResolvedOpcode.BoolNot } not:
        return Not(From(not.E));
      case BinaryExpr { ResolvedOp: ResolvedOp.And } and:
        return And(From(and.E0), From(and.E1));
      case BinaryExpr { ResolvedOp: ResolvedOp.Or } or:
        return Not(And(Not(From(or.E0)), Not(From(or.E1))));
      case BinaryExpr { ResolvedOp: ResolvedOp.Imp } implies:
        return Not(And(From(implies.E0), Not(From(implies.E1))));
      case ITEExpr conditional:
        var (test, then, otherwise) = (From(conditional.Test), From(conditional.Thn), From(conditional.Els));
        return new Learned(
          Either(Both(test.WhenTrue, then.WhenTrue), Both(test.WhenFalse, otherwise.WhenTrue)),
          Either(Both(test.WhenTrue, then.WhenFalse), Both(test.WhenFalse, otherwise.WhenFalse)));
      case MemberSelectExpr { Member: DatatypeDiscriminator } discriminator:
        var ctor = Datatypes.TestedBy(discriminator);
        return Datatypes.ShapeOf(ctor.EnclosingDatatype!) switch {
          DatatypeShape.Record => Constant(true),
          DatatypeShape.Sealed when VariableOf(discriminator.Obj) is { } variable =>
            new Learned([new KnownConstructor(variable, ctor)], Nothing),
          _ => new Learned(Nothing, Nothing),
        };
      default:
        return new Learned(Nothing, Nothing);
    }
  }

  /// <summary>What Dart learns about the scrutinee in the case of a pattern.</summary>
  public ImmutableHashSet<KnownConstructor> FromCase(Expression source, ExtendedPattern pattern) {
    if (VariableOf(source) is not { } variable) {
      return Nothing;
    }

    return pattern switch {
      DisjunctivePattern either => either.Alternatives.Select(p => FromCase(source, p)).Aggregate((a, b) => a.Intersect(b)),
      IdPattern { Ctor: { } ctor } when Datatypes.ShapeOf(ctor.EnclosingDatatype!) == DatatypeShape.Sealed =>
        [new KnownConstructor(variable, ctor)],
      _ => Nothing,
    };
  }

  /// <summary>
  /// The constructor whose class is the Dart type of an expression, or null when its Dart type is the
  /// sealed class or the datatype has another shape.
  /// </summary>
  public DatatypeCtor? Of(Expression expr) {
    expr = erasure.Strip(expr);
    if (VariableOf(expr) is { } variable) {
      return known.FirstOrDefault(k => ReferenceEquals(k.Variable, variable))?.Constructor;
    }

    return expr switch {
      DatatypeValue { Ctor: { EnclosingDatatype: not TupleTypeDecl } ctor } when
        Datatypes.ShapeOf(ctor.EnclosingDatatype!) == DatatypeShape.Sealed => ctor,
      ITEExpr or NestedMatchExpr => Branches(expr, Of).Distinct().ToList() is [{ } same] ? same : null,
      _ => null,
    };
  }

  /// <summary>
  /// Whether the Dart type of an expression is, or as a record contains, the class of one constructor.
  /// For a choice between records, one such branch is enough.
  /// </summary>
  public bool IsNarrow(Expression expr) {
    expr = erasure.Strip(expr);
    return Of(expr) != null || expr switch {
      DatatypeValue { Ctor.EnclosingDatatype: TupleTypeDecl } tuple => tuple.Arguments.Any(IsNarrow),
      ITEExpr or NestedMatchExpr when expr.Type.NormalizeExpand() is UserDefinedType { ResolvedClass: TupleTypeDecl } =>
        Branches(expr, IsNarrow).Any(narrow => narrow),
      _ => false,
    };
  }

  /// <summary>Whether Dart knows that two expressions have different constructors, so are never equal.</summary>
  public bool AreUnrelated(Expression left, Expression right) =>
    (erasure.Strip(left), erasure.Strip(right)) is (
      DatatypeValue { Ctor.EnclosingDatatype: TupleTypeDecl } a, DatatypeValue { Ctor.EnclosingDatatype: TupleTypeDecl } b)
      ? a.Arguments.Zip(b.Arguments).Any(pair => AreUnrelated(pair.First, pair.Second))
      : Of(left) is { } first && Of(right) is { } second && first != second;

  /// <summary>
  /// Whether Dart's analyzer would report something in a compiled expression, because it knows a
  /// constructor there: a test that is always true, a match with dead cases, or an equality of two
  /// values that are never equal. These are the questions the checker asks, in the same places.
  /// </summary>
  public bool HasReport(Expression expr) {
    expr = erasure.Strip(expr);
    switch (expr) {
      case MemberSelectExpr { Member: DatatypeDiscriminator } test when Of(test.Obj) == Datatypes.TestedBy(test):
      case BinaryExpr { ResolvedOp: ResolvedOp.EqCommon or ResolvedOp.NeqCommon } equality
          when AreUnrelated(equality.E0, equality.E1):
        return true;
      case ITEExpr conditional:
        var outcome = From(conditional.Test);
        return HasReport(conditional.Test)
          || With(outcome.WhenTrue, () => HasReport(conditional.Thn))
          || With(outcome.WhenFalse, () => HasReport(conditional.Els));
      case BinaryExpr { ResolvedOp: ResolvedOp.And or ResolvedOp.Or or ResolvedOp.Imp } binary:
        var left = From(binary.E0);
        return HasReport(binary.E0)
          || With(binary.ResolvedOp == ResolvedOp.Or ? left.WhenFalse : left.WhenTrue, () => HasReport(binary.E1));
      case ComprehensionExpr comprehension when CollectionRange.Of(comprehension) is { } range:
        return HasReport(range.Source) || HasReport(range.Conditions, comprehension.Term);
      case NestedMatchExpr match:
        return IsNarrow(match.Source) || HasReport(match.Source)
          || match.Cases.Any(c => With(FromCase(match.Source, c.Pat), () => HasReport(c.Body)));
      case LetExpr let:
        foreach (var (pattern, value) in let.LHSs.Zip(let.RHSs).Where(pair => !erasure.IsDropped(pair.First))) {
          if (HasReport(value)) {
            return true;
          }

          if (pattern.Var is { } bound) {
            Bind(bound, value);
          }
        }

        return HasReport(let.Body);
      default:
        return erasure.Children(expr).Any(HasReport);
    }
  }

  // Each condition is reached only when the ones before it hold, and the term when all of them do.
  private bool HasReport(IReadOnlyList<Expression> conditions, Expression term) =>
    conditions.Count == 0
      ? HasReport(term)
      : HasReport(conditions[0])
        || With(From(conditions[0]).WhenTrue, () => HasReport([.. conditions.Skip(1)], term));

  private List<T> Branches<T>(Expression choice, System.Func<Expression, T> compute) {
    if (choice is ITEExpr conditional) {
      var learned = From(conditional.Test);
      return [
        With(learned.WhenTrue, () => compute(conditional.Thn)),
        With(learned.WhenFalse, () => compute(conditional.Els)),
      ];
    }

    var match = (NestedMatchExpr)choice;
    return match.Cases.Select(c => With(FromCase(match.Source, c.Pat), () => compute(c.Body))).ToList();
  }

  private static Learned Constant(bool value) => value ? new Learned(Nothing, null) : new Learned(null, Nothing);

  private static Learned Not(Learned learned) => new(learned.WhenFalse, learned.WhenTrue);

  private static Learned And(Learned left, Learned right) => new(
    Both(left.WhenTrue, right.WhenTrue),
    Either(left.WhenFalse, Both(left.WhenTrue, right.WhenFalse)));

  private static ImmutableHashSet<KnownConstructor>? Both(
    ImmutableHashSet<KnownConstructor>? a, ImmutableHashSet<KnownConstructor>? b) =>
    a == null || b == null ? null : a.Union(b);

  private static ImmutableHashSet<KnownConstructor>? Either(
    ImmutableHashSet<KnownConstructor>? a, ImmutableHashSet<KnownConstructor>? b) =>
    a == null ? b : b == null ? a : a.Intersect(b);
}
