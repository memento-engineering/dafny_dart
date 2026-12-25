using System.Collections.Immutable;
using ResolvedOp = Microsoft.Dafny.BinaryExpr.ResolvedOpcode;

namespace DafnyDart.Model;

/// <summary>
/// A variable or <c>this</c>, followed by zero or more reads of hidden fields. These are what Dart gives a
/// narrower type after a test, except for <c>this</c> itself, which always keeps its type. It does so for
/// a private final field and not for a public one, so a field of a datatype that Dart callers can look
/// into is never part of a place, and neither is a tuple component.
/// </summary>
/// <param name="Variable">Where the place starts, or null when it starts at <c>this</c>.</param>
/// <param name="Owner">The place whose field this is, or null for the start itself.</param>
/// <param name="Field">The Dafny name of the field, or null for the start itself.</param>
public sealed record Place(IVariable? Variable, Place? Owner = null, string? Field = null) {
  /// <summary>The place of a field of the value that is here.</summary>
  public Place Of(string field) => new(Variable, this, field);

  /// <summary>Whether Dart can give the value here a narrower type.</summary>
  public bool CanBeNarrowed => Variable != null || Owner != null;
}

/// <summary>A place that Dart knows to hold a value of one constructor.</summary>
public sealed record KnownConstructor(Place Place, DatatypeCtor Constructor);

/// <summary>
/// What Dart learns from a condition. Null stands for an outcome that cannot happen, so a condition
/// that is always true has a null <paramref name="WhenFalse"/>.
/// </summary>
public sealed record Learned(ImmutableHashSet<KnownConstructor>? WhenTrue, ImmutableHashSet<KnownConstructor>? WhenFalse);

/// <summary>
/// Follows Dart's type promotion. After <c>option is Some&lt;T&gt;</c> Dart gives the variable the type
/// <c>Some&lt;T&gt;</c>, and from there on a <c>None()</c> case is dead code and a switch statement over the
/// variable no longer counts as exhaustive. The same holds for a hidden field of a variable or of <c>this</c>, and for an
/// expression whose Dart type is the class of one constructor from the start, such as
/// <c>Some&lt;T&gt;(x)</c>, or a lambda that returns one, called where it stands.
/// </summary>
public sealed class KnownConstructors {
  private static readonly ImmutableHashSet<KnownConstructor> Nothing = [];

  private readonly CompiledProgram program;
  private readonly Erasure erasure;
  private readonly IVariable? walked;
  private readonly Dictionary<IVariable, Learned> conditions = [];
  private ImmutableHashSet<KnownConstructor> known = Nothing;

  /// <summary>
  /// Creates the tracker for one function body. With <paramref name="walked"/>, a sequence parameter,
  /// it follows a loop over that sequence, where the first element is a variable. The parameter stands
  /// for that variable: a sequence has no constructor of its own, and a walk uses it in no other way.
  /// </summary>
  public KnownConstructors(CompiledProgram program, Erasure erasure, IVariable? walked = null) {
    this.program = program;
    this.erasure = erasure;
    this.walked = walked;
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
          DatatypeShape.Sealed when PlaceOf(discriminator.Obj) is { CanBeNarrowed: true } place =>
            new Learned([new KnownConstructor(place, ctor)], Nothing),
          _ => new Learned(Nothing, Nothing),
        };
      default:
        return new Learned(Nothing, Nothing);
    }
  }

  /// <summary>What Dart learns about the scrutinee and its hidden fields in the case of a pattern.</summary>
  public ImmutableHashSet<KnownConstructor> FromCase(Expression source, ExtendedPattern pattern) =>
    PlaceOf(source) is { } place ? FromPattern(place, pattern) : Nothing;

  private ImmutableHashSet<KnownConstructor> FromPattern(Place place, ExtendedPattern pattern) {
    switch (pattern) {
      case DisjunctivePattern either:
        return either.Alternatives.Select(p => FromPattern(place, p)).Aggregate((a, b) => a.Intersect(b));
      case IdPattern { Ctor: { } ctor } constructor:
        var learned = place.CanBeNarrowed && program.ShapeOf(ctor.EnclosingDatatype!) == DatatypeShape.Sealed
          ? Nothing.Add(new KnownConstructor(place, ctor))
          : Nothing;
        return ctor.Formals.Zip(constructor.Arguments ?? [])
          .Where(pair => IsPartOfPlaces(ctor.EnclosingDatatype!, pair.First.Name))
          .Aggregate(learned, (known, pair) => known.Union(FromPattern(place.Of(pair.First.Name), pair.Second)));
      default:
        return Nothing;
    }
  }

  // The place of an expression, or null when Dart promotes no such expression. The first element of the
  // walked sequence is a variable in the Dart, so a hidden field of it is a place too.
  private Place? PlaceOf(Expression expr) => erasure.Strip(expr) switch {
    SeqSelectExpr first when walked != null && Walk.IsFirst(first, walked, erasure) => new Place(walked),
    IdentifierExpr id => new Place(id.Var),
    ThisExpr => new Place(Variable: null),
    MemberSelectExpr { Member: DatatypeDestructor { EnclosingClass: DatatypeDecl datatype } field } select
      when IsPartOfPlaces(datatype, field.Name) => PlaceOf(select.Obj)?.Of(field.Name),
    _ => null,
  };

  // A field that some constructor lacks cannot be read with a dot.
  private bool IsPartOfPlaces(DatatypeDecl datatype, string field) =>
    program.IsProvidedOnly(datatype) && Datatypes.IsInEveryConstructor(datatype, field);

  /// <summary>
  /// The constructor whose class is the Dart type of an expression, or null when its Dart type is the
  /// sealed class or the datatype has another shape.
  /// </summary>
  public DatatypeCtor? Of(Expression expr) => Results(expr, OfResult).Distinct().ToList() is [{ } same] ? same : null;

  private DatatypeCtor? OfResult(Expression expr) => expr switch {
    IdentifierExpr or MemberSelectExpr or SeqSelectExpr =>
      PlaceOf(expr) is { } place ? known.FirstOrDefault(k => k.Place == place)?.Constructor : null,
    DatatypeValue { Ctor: { EnclosingDatatype: not TupleTypeDecl } ctor } when
      program.ShapeOf(ctor.EnclosingDatatype!) == DatatypeShape.Sealed => ctor,
    _ => null,
  };

  /// <summary>
  /// Whether the Dart type of an expression is, or as a record contains, the class of one constructor.
  /// For a choice between records, one such branch is enough.
  /// </summary>
  public bool IsNarrow(Expression expr) => Of(expr) != null
    || Results(expr, result => AsTuple(result) is { } tuple && tuple.Arguments.Any(IsNarrow)).Contains(true);

  /// <summary>
  /// Computes something for each expression that an expression has its Dart type from, where Dart knows
  /// what it learns on the way there. These are the branches of a choice, and what a lambda returns when
  /// it is called where it stands: a function literal names no result type, so Dart infers it. Any other
  /// function has a declared result type, which gives the default of <typeparamref name="T"/>.
  /// <paramref name="calls"/> is how often the value of the expression is called.
  /// </summary>
  private List<T?> Results<T>(Expression expr, System.Func<Expression, T> compute, int calls = 0) {
    expr = erasure.Strip(expr);
    switch (expr) {
      case ITEExpr or NestedMatchExpr:
        return Branches(expr, branch => Results(branch, compute, calls)).SelectMany(results => results).ToList();
      case ApplyExpr call:
        return Results(call.Function, compute, calls + 1);
      case LambdaExpr lambda when calls > 0:
        return Results(lambda.Body, compute, calls - 1);
      case LetExpr let:
        foreach (var (pattern, value) in let.LHSs.Zip(let.RHSs)) {
          if (pattern.Var is { } bound) {
            Bind(bound, value);
          }
        }

        return Results(let.Body, compute, calls);
      default:
        return [calls == 0 ? compute(expr) : default];
    }
  }

  private static DatatypeValue? AsTuple(Expression expr) =>
    expr is DatatypeValue { Ctor.EnclosingDatatype: TupleTypeDecl } tuple ? tuple : null;

  /// <summary>
  /// Whether a pattern of a match looks at a hidden field whose constructor Dart knows, below the
  /// scrutinee. Dart gives the field its narrower type there too. A test for another constructor is then
  /// dead code, and with a variable for the field the switch does not count as exhaustive.
  /// </summary>
  public bool LooksAtKnownField(NestedMatchExpr match) =>
    PlaceOf(match.Source) is { } source
      && known.Any(k => FieldsBetween(source, k.Place) is { Count: > 0 } fields && match.Cases.Any(c => LooksAt(c.Pat, fields)));

  // The fields that lead from one place to another, or null when they do not.
  private static ImmutableList<string>? FieldsBetween(Place from, Place to) =>
    from == to ? []
    : to is { Owner: { } owner, Field: { } field } ? FieldsBetween(from, owner)?.Add(field)
    : null;

  // Whether the Dart pattern names the field at the end of the path. It leaves out a field whose pattern
  // is a wildcard or an unused variable. A variable for a value on the way there starts afresh.
  private bool LooksAt(ExtendedPattern pattern, ImmutableList<string> fields) => pattern switch {
    DisjunctivePattern either => either.Alternatives.Any(p => LooksAt(p, fields)),
    IdPattern { Ctor: { } ctor, Arguments: { } arguments } => fields.IsEmpty
      || ctor.Formals.Zip(arguments).Any(pair => pair.First.Name == fields[0] && LooksAt(pair.Second, fields.RemoveAt(0))),
    IdPattern { ResolvedLit: null, BoundVar: { } variable } => fields.IsEmpty && !NameTable.IsWildcard(variable) && erasure.IsUsed(variable),
    _ => false,
  };

  /// <summary>Whether Dart knows that two expressions have different constructors, so are never equal.</summary>
  public bool AreUnrelated(Expression left, Expression right) =>
    (Results(left, AsTuple), Results(right, AsTuple)) is ([{ } a], [{ } b])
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
        return IsNarrow(match.Source) || LooksAtKnownField(match) || HasReport(match.Source)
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
