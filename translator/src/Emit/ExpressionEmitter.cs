using DafnyDart.Model;
using ResolvedOp = Microsoft.Dafny.BinaryExpr.ResolvedOpcode;

namespace DafnyDart.Emit;

/// <summary>
/// Writes the expressions of one function. <see cref="Value"/> is the dispatch for everything that is
/// not integer arithmetic; the other parts of the class hold integers, collections and patterns.
/// </summary>
public sealed partial class ExpressionEmitter {
  private readonly NameTable names;
  private readonly TypeEmitter types;
  private readonly Erasure erasure;

  /// <summary>Creates the emitter for the body that <paramref name="erasure"/> was made for.</summary>
  public ExpressionEmitter(NameTable names, TypeEmitter types, Erasure erasure) {
    this.names = names;
    this.types = types;
    this.erasure = erasure;
  }

  /// <summary>The Dart whose value is the value of the Dafny expression, in the Dart type of its type.</summary>
  public DartExpr Value(Expression expr) {
    expr = erasure.Strip(expr);
    return Arithmetic(expr) ?? expr switch {
      StringLiteralExpr literal => DartExpr.Primary(StringLiteral.Of(literal)),
      LiteralExpr { Value: bool value } => DartExpr.Primary(value ? "true" : "false"),
      IdentifierExpr id => DartExpr.Primary(names.Local(id.Var)),
      UnaryOpExpr { ResolvedOp: UnaryOpExpr.ResolvedOpcode.BoolNot } not => Not(not.E),
      BinaryExpr binary => Binary(binary),
      ITEExpr conditional =>
        DartExpr.Conditional(Value(conditional.Test), Value(conditional.Thn), Value(conditional.Els)),
      NestedMatchExpr match => Switch(match),
      FunctionCallExpr call => Call(call),
      DatatypeValue value => Construct(value),
      MemberSelectExpr select => Member(select),
      SeqDisplayExpr or SetDisplayExpr or MapDisplayExpr => Display(expr),
      SeqSelectExpr select => Select(select),
      SeqUpdateExpr update => Update(update),
      QuantifierExpr quantifier => Quantifier(quantifier),
      SetComprehension comprehension => Comprehension(comprehension),
      _ => throw Unsupported(expr),
    };
  }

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
      case BinaryExpr comparison when EmptinessTest(comparison) is { } test:
        return test.Collection.Dot(test.IsEmpty ? "isNotEmpty" : "isEmpty");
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
      case ResolvedOp.InSeq or ResolvedOp.InSet or ResolvedOp.InMap: return Contains(e);
      case ResolvedOp.NotInSeq or ResolvedOp.NotInSet or ResolvedOp.NotInMap: return DartExpr.Unary("!", Contains(e));
      case ResolvedOp.Iff or ResolvedOp.EqCommon or ResolvedOp.SetEq or ResolvedOp.SeqEq or ResolvedOp.MapEq:
        return Compare(e, "==", Emit.Binding.Equality);
      case ResolvedOp.NeqCommon or ResolvedOp.SetNeq or ResolvedOp.SeqNeq or ResolvedOp.MapNeq:
        return Compare(e, "!=", Emit.Binding.Equality);
      case ResolvedOp.Lt: return Compare(e, "<", Emit.Binding.Relational);
      case ResolvedOp.Le: return Compare(e, "<=", Emit.Binding.Relational);
      case ResolvedOp.Gt: return Compare(e, ">", Emit.Binding.Relational);
      case ResolvedOp.Ge: return Compare(e, ">=", Emit.Binding.Relational);
      default: throw Unsupported(e);
    }
  }

  private DartExpr Call(FunctionCallExpr call) =>
    DartExpr.Primary($"{names.Of(call.Function)}{types.DerivedArguments(call.TypeApplication_JustFunction)}"
      + $"({Arguments(Erasure.CompiledArguments(call.Function.Ins, call.Args))})");

  private string Arguments(IEnumerable<Expression> arguments) => DartExpr.List(arguments.Select(Value));

  private DartExpr Construct(DatatypeValue value) {
    var ctor = value.Ctor!;
    var datatype = ctor.EnclosingDatatype!;
    var arguments = Erasure.CompiledArguments(ctor.Formals, value.Arguments).ToList();
    if (datatype is TupleTypeDecl) {
      return DartExpr.Primary($"({Arguments(arguments)})");
    }

    var shape = Datatypes.ShapeOf(datatype);
    if (shape == DatatypeShape.Enum) {
      return DartExpr.Primary(names.Qualified(ctor));
    }

    var typeArguments = value.Type.NormalizeExpand().TypeArgs;
    var parameters = new HashSet<TypeParameter>();
    typeArguments.ForEach(t => t.AddFreeTypeParameters(parameters));
    var isConst = arguments.Count == 0 && parameters.Count == 0;
    var name = names.Of(shape == DatatypeShape.Record ? datatype : ctor);
    return DartExpr.Primary($"{(isConst ? "const " : "")}{name}{types.DerivedArguments(typeArguments)}({Arguments(arguments)})");
  }

  private DartExpr Member(MemberSelectExpr select) {
    switch (select.Member) {
      case DatatypeDiscriminator:
        return Discriminator(select, negated: false);
      case DatatypeDestructor { EnclosingClass: TupleTypeDecl } component:
        return Value(select.Obj).Dot($"${int.Parse(component.Name) + 1}");
      case DatatypeDestructor { EnclosingClass: DatatypeDecl datatype } field
          when Datatypes.IsInEveryConstructor(datatype, field.Name):
        return Value(select.Obj).Dot(NameTable.Field(field.CorrespondingFormals[0]));
      case SpecialField { SpecialId: SpecialField.ID.Keys }:
        return Value(select.Obj).Dot("keys");
      default:
        throw Unsupported(select);
    }
  }

  private DartExpr Discriminator(MemberSelectExpr select, bool negated) {
    var ctor = Datatypes.TestedBy(select);
    switch (Datatypes.ShapeOf(ctor.EnclosingDatatype!)) {
      case DatatypeShape.Enum:
        return DartExpr.Binary(Value(select.Obj), negated ? "!=" : "==", DartExpr.Primary(names.Qualified(ctor)),
          Emit.Binding.Equality);
      case DatatypeShape.Record:
        return DartExpr.Primary(negated ? "false" : "true");
      default:
        var type = names.Of(ctor) + types.DerivedArguments(select.Obj.Type.NormalizeExpand().TypeArgs);
        return DartExpr.Binary(Value(select.Obj), negated ? "is!" : "is", DartExpr.Primary(type), Emit.Binding.Relational);
    }
  }

  private DartExpr Switch(NestedMatchExpr match) {
    var cases = match.Cases.Select(c => $"{Pattern(c.Pat, match.Source.Type)} => {Value(c.Body).Text}, ");
    return DartExpr.Primary($"switch ({Value(match.Source).Text}) {{ {string.Concat(cases)}}}");
  }
}
