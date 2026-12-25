using System.Collections.Immutable;
using DafnyDart.Model;
using ResolvedOp = Microsoft.Dafny.BinaryExpr.ResolvedOpcode;

namespace DafnyDart.Check;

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

  private readonly CompiledProgram program;
  private readonly Erasure erasure;
  private readonly Dictionary<IVariable, Learned> conditions = [];
  private ImmutableHashSet<KnownConstructor> known = Nothing;

  /// <summary>Creates the tracker for one function body.</summary>
  public KnownConstructors(CompiledProgram program, Erasure erasure) {
    this.program = program;
    this.erasure = erasure;
  }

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
        return program.ShapeOf(ctor.EnclosingDatatype!) switch {
          DatatypeShape.Record => Constant(true),
          DatatypeShape.Sealed when erasure.Strip(discriminator.Obj) is IdentifierExpr id =>
            new Learned([new KnownConstructor(id.Var, ctor)], Nothing),
          _ => new Learned(Nothing, Nothing),
        };
      default:
        return new Learned(Nothing, Nothing);
    }
  }

  /// <summary>What Dart learns about the scrutinee in the case of a pattern.</summary>
  public ImmutableHashSet<KnownConstructor> FromCase(Expression source, ExtendedPattern pattern) {
    if (erasure.Strip(source) is not IdentifierExpr id) {
      return Nothing;
    }

    return pattern switch {
      DisjunctivePattern either => either.Alternatives.Select(p => FromCase(source, p)).Aggregate((a, b) => a.Intersect(b)),
      IdPattern { Ctor: { } ctor } when program.ShapeOf(ctor.EnclosingDatatype!) == DatatypeShape.Sealed =>
        [new KnownConstructor(id.Var, ctor)],
      _ => Nothing,
    };
  }

  /// <summary>
  /// The constructor whose class is the Dart type of an expression, or null when its Dart type is the
  /// sealed class or the datatype has another shape.
  /// </summary>
  public DatatypeCtor? Of(Expression expr) {
    expr = erasure.Strip(expr);
    return expr switch {
      IdentifierExpr id => known.FirstOrDefault(k => ReferenceEquals(k.Variable, id.Var))?.Constructor,
      DatatypeValue { Ctor: { EnclosingDatatype: not TupleTypeDecl } ctor } when
        program.ShapeOf(ctor.EnclosingDatatype!) == DatatypeShape.Sealed => ctor,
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
