using DafnyDart.Model;
using ResolvedOp = Microsoft.Dafny.BinaryExpr.ResolvedOpcode;

namespace DafnyDart.Emit;

/// <summary>
/// Writes the expressions of one function. <see cref="Value"/> is the dispatch for everything that is
/// not arithmetic; the other parts of the class hold integers, reals, collections, functions and patterns.
/// </summary>
public sealed partial class ExpressionEmitter {
  private readonly NameTable names;
  private readonly TypeEmitter types;
  private readonly Erasure erasure;
  private readonly LocalScope scope;
  private readonly Walk? walk;
  private bool inFull;
  private bool inConstant;

  /// <summary>
  /// Creates the emitter for the body that <paramref name="erasure"/> was made for. Whoever writes a
  /// block around an expression adds the variables of that block to <paramref name="scope"/>. In a
  /// <paramref name="walk"/> the first element of the sequence is the loop variable.
  /// </summary>
  public ExpressionEmitter(NameTable names, TypeEmitter types, Erasure erasure, LocalScope scope, Walk? walk = null) {
    this.names = names;
    this.types = types;
    this.erasure = erasure;
    this.scope = scope;
    this.walk = walk;
  }

  /// <summary>The Dart whose value is the value of the Dafny expression, in the Dart type of its type.</summary>
  public DartExpr Value(Expression expr) => Value(expr, place: null);

  /// <summary>
  /// The same for an expression that stands where Dart knows the type already, such as an argument.
  /// There an enum value and an empty collection of the type <paramref name="place"/> are written
  /// short; see "Dot shorthands" in docs/subset.md.
  /// </summary>
  public DartExpr Value(Expression expr, Type? place) {
    expr = erasure.Strip(expr);
    return Real(expr) ?? Arithmetic(expr) ?? expr switch {
      StringLiteralExpr literal => String(literal, place),
      CharLiteralExpr literal => DartExpr.Primary(CharLiteral.Of(literal)),
      LiteralExpr { Value: bool value } => DartExpr.Primary(value ? "true" : "false"),
      IdentifierExpr id => DartExpr.Primary(names.Local(id.Var)),
      ThisExpr => DartExpr.Primary("this"),
      UnaryOpExpr { ResolvedOp: UnaryOpExpr.ResolvedOpcode.BoolNot } not => Not(not.E),
      BinaryExpr binary => Binary(binary),
      ITEExpr conditional =>
        DartExpr.Conditional(Value(conditional.Test), Value(conditional.Thn, place), Value(conditional.Els, place)),
      NestedMatchExpr match => Switch(match, place),
      FunctionCallExpr call => Call(call),
      ApplyExpr call => Apply(call),
      LambdaExpr lambda => Lambda(lambda),
      DatatypeValue value => Construct(value, place),
      MemberSelectExpr select => Member(select),
      SeqDisplayExpr or SetDisplayExpr or MapDisplayExpr => Display(expr, place),
      SeqSelectExpr select => Select(select),
      SeqUpdateExpr update => Update(update),
      QuantifierExpr quantifier => Quantifier(quantifier),
      SetComprehension comprehension => Comprehension(comprehension),
      _ => throw Unsupported(expr),
    };
  }

  /// <summary>The new value of a parameter in a tail call, where nothing is written short.</summary>
  public DartExpr NewValue(Expression expr) {
    inFull = true;
    var value = Value(expr);
    inFull = false;
    return value;
  }

  /// <summary>
  /// The default value of a parameter: a Dart constant, as <see cref="Constants"/> accepts it. A
  /// constructor call has <c>const</c> in front, an empty collection too; a literal needs none, and an
  /// empty sequence of type string is one.
  /// </summary>
  public string Default(Expression expr, Type place) {
    expr = erasure.Strip(expr);
    inConstant = true;
    var value = Value(expr, place).Text;
    inConstant = false;
    // One `const` in front makes everything inside it constant.
    var isCall = TypeFacts.Newtype(expr.Type) != null
      || (expr is SeqDisplayExpr or SetDisplayExpr or MapDisplayExpr && !TypeFacts.IsString(expr.Type))
      || expr is DatatypeValue { Ctor: { } ctor } && names.ShapeOf(ctor.EnclosingDatatype!) != DatatypeShape.Enum;
    return isCall ? $"const {value}" : value;
  }

  private string EnumValue(DatatypeCtor ctor, Type? place) =>
    !inFull && place?.NormalizeExpand() is UserDefinedType { ResolvedClass: { } type } && type == ctor.EnclosingDatatype
      ? $".{names.Of(ctor)}"
      : names.Qualified(ctor);

  /// <summary>
  /// The Dart for the negation of a Dafny expression. Negating a negation, a length test or a
  /// discriminator gives the opposite and not a `!` in front.
  /// </summary>
  private DartExpr Not(Expression expr) {
    expr = erasure.Strip(expr);
    switch (expr) {
      case UnaryOpExpr { ResolvedOp: UnaryOpExpr.ResolvedOpcode.BoolNot } not:
        return Value(not.E);
      case MemberSelectExpr { Member: DatatypeDiscriminator } select:
        return Discriminator(select, negated: true);
      case BinaryExpr { ResolvedOp: ResolvedOp.NotInSeq or ResolvedOp.NotInSet or ResolvedOp.NotInMap } membership:
        return Contains(membership);
      case BinaryExpr comparison when EmptinessTest.Of(comparison, erasure) is { } test:
        return Value(test.Collection).Dot(test.IsEmpty ? "isNotEmpty" : "isEmpty");
      default:
        return DartExpr.Unary("!", Value(expr));
    }
  }

  private static RefusalException Unsupported(Expression expr) =>
    new(expr.Origin, $"expression of kind {expr.GetType().Name}", "the translator has no Dart for it");

  private DartExpr Binary(BinaryExpr e) {
    switch (e.ResolvedOp) {
      case ResolvedOp.And: return DartExpr.Binary(Value(e.E0), "&&", Value(e.E1), Emit.Binding.And);
      case ResolvedOp.Or: return DartExpr.Binary(Value(e.E0), "||", Value(e.E1), Emit.Binding.Or);
      case ResolvedOp.Imp: return DartExpr.Binary(Not(e.E0), "||", Value(e.E1), Emit.Binding.Or);
      case ResolvedOp.Concat: return DartExpr.Binary(Value(e.E0), "+", Value(e.E1), Emit.Binding.Additive);
      case ResolvedOp.Union: return Value(e.E0).Dot($"union({Value(e.E1).Text})");
      case ResolvedOp.Intersection: return Value(e.E0).Dot($"intersection({Value(e.E1).Text})");
      case ResolvedOp.SetDifference: return Value(e.E0).Dot($"difference({Value(e.E1).Text})");
      case ResolvedOp.Subset: return Value(e.E0).Dot($"isSubsetOf({Value(e.E1).Text})");
      case ResolvedOp.Prefix: return Value(e.E0).Dot($"isPrefixOf({Value(e.E1).Text})");
      case ResolvedOp.ProperPrefix: return Value(e.E0).Dot($"isProperPrefixOf({Value(e.E1).Text})");
      case ResolvedOp.InSeq or ResolvedOp.InSet or ResolvedOp.InMap: return Contains(e);
      case ResolvedOp.NotInSeq or ResolvedOp.NotInSet or ResolvedOp.NotInMap: return DartExpr.Unary("!", Contains(e));
      case ResolvedOp.Iff or ResolvedOp.EqCommon or ResolvedOp.SetEq or ResolvedOp.SeqEq or ResolvedOp.MapEq:
        return Compare(e, "==", Emit.Binding.Equality);
      case ResolvedOp.NeqCommon or ResolvedOp.SetNeq or ResolvedOp.SeqNeq or ResolvedOp.MapNeq:
        return Compare(e, "!=", Emit.Binding.Equality);
      case ResolvedOp.Lt or ResolvedOp.LtChar: return Compare(e, "<", Emit.Binding.Relational);
      case ResolvedOp.Le or ResolvedOp.LeChar: return Compare(e, "<=", Emit.Binding.Relational);
      case ResolvedOp.Gt or ResolvedOp.GtChar: return Compare(e, ">", Emit.Binding.Relational);
      case ResolvedOp.Ge or ResolvedOp.GeChar: return Compare(e, ">=", Emit.Binding.Relational);
      default: throw Unsupported(e);
    }
  }

  // A static method is called on its class, which takes no type arguments there.
  private DartExpr Call(FunctionCallExpr call) {
    var arguments = $"{types.DerivedArguments(Members.TypeArguments(call))}({Arguments(call.Function.Ins, call.Args, names.Local)})";
    return Members.Receiver(call) is { } receiver
      ? MemberOf(receiver, names.Of(call.Function), arguments)
      : DartExpr.Primary(names.Qualified(call.Function) + arguments);
  }

  // A member of `this` is written without it, unless a variable in scope has the name.
  private DartExpr MemberOf(Expression receiver, string name, string arguments = "") =>
    erasure.Strip(receiver) is ThisExpr && !scope.Contains(name)
      ? DartExpr.Primary(name + arguments)
      : Value(receiver).Dot(name + arguments);

  private string Arguments(IEnumerable<Expression> arguments) => DartExpr.List(arguments.Select(Value));

  // The arguments of a generated function or constructor. Its declaration gives each place its type; a
  // parameter that is declared with a type parameter gives none.
  private string Arguments(List<Formal> formals, List<Expression> arguments, System.Func<Formal, string> nameOf) =>
    DartExpr.Arguments(formals.Zip(arguments).Where(pair => !pair.First.IsGhost)
      .Select(pair => (pair.First.IsNameOnly ? nameOf(pair.First) : null, Value(pair.Second, pair.First.Type))));

  private DartExpr Construct(DatatypeValue value, Type? place) {
    var ctor = value.Ctor!;
    var datatype = ctor.EnclosingDatatype!;
    if (datatype is TupleTypeDecl) {
      return DartExpr.Primary($"({Arguments(Erasure.CompiledArguments(ctor.Formals, value.Arguments))})");
    }

    var shape = names.ShapeOf(datatype);
    if (shape == DatatypeShape.Enum) {
      return DartExpr.Primary(EnumValue(ctor, place));
    }

    var arguments = Arguments(ctor.Formals, value.Arguments, names.FieldArgument);
    var isConst = arguments == "" && !inConstant && Constants.IsClosed(value.Type);
    var name = names.Of(shape == DatatypeShape.Record ? datatype : ctor);
    var constructor = shape == DatatypeShape.Record && names.IsProvidedOnly(datatype) ? "._" : "";
    return DartExpr.Primary($"{(isConst ? "const " : "")}{name}{types.DerivedArguments(value.Type.NormalizeExpand().TypeArgs)}"
      + $"{constructor}({arguments})");
  }

  private DartExpr Member(MemberSelectExpr select) {
    switch (select.Member) {
      case Function function:
        return FunctionValue(select, function);
      case DatatypeDiscriminator:
        return Discriminator(select, negated: false);
      case DatatypeDestructor { EnclosingClass: TupleTypeDecl } component:
        return Value(select.Obj).Dot($"${int.Parse(component.Name) + 1}");
      case DatatypeDestructor { EnclosingClass: DatatypeDecl datatype } field
          when Datatypes.IsInEveryConstructor(datatype, field.Name):
        return MemberOf(select.Obj, names.Field(datatype, field.CorrespondingFormals[0]));
      case SpecialField { SpecialId: SpecialField.ID.Keys }:
        return Value(select.Obj).Dot("keys");
      case SpecialField { SpecialId: SpecialField.ID.Floor }:
        return Value(select.Obj).Dot("floor()");
      default:
        throw Unsupported(select);
    }
  }

  private DartExpr Discriminator(MemberSelectExpr select, bool negated) {
    var ctor = Datatypes.TestedBy(select);
    switch (names.ShapeOf(ctor.EnclosingDatatype!)) {
      case DatatypeShape.Enum:
        return DartExpr.Binary(Value(select.Obj), negated ? "!=" : "==", DartExpr.Primary(EnumValue(ctor, select.Obj.Type)),
          Emit.Binding.Equality);
      case DatatypeShape.Record:
        return DartExpr.Primary(negated ? "false" : "true");
      default:
        var type = names.Of(ctor) + types.DerivedArguments(select.Obj.Type.NormalizeExpand().TypeArgs);
        return DartExpr.Binary(Value(select.Obj), negated ? "is!" : "is", DartExpr.Primary(type), Emit.Binding.Relational);
    }
  }

  private DartExpr Switch(NestedMatchExpr match, Type? place) {
    var cases = match.Cases.Select(c => $"{Pattern(c.Pat, match.Source.Type)} => "
      + $"{scope.With(Bound(c.Pat), () => Value(c.Body, place)).Text}, ");
    return DartExpr.Primary($"switch ({Value(match.Source).Text}) {{ {string.Concat(cases)}}}");
  }
}
