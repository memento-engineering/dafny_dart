using DafnyDart.Model;
using ResolvedOp = Microsoft.Dafny.BinaryExpr.ResolvedOpcode;

namespace DafnyDart.Emit;

// Integers have two Dart forms. The value form has the Dart type of the Dafny type: a BigInt, or the
// extension type of a bounded newtype. The native form is a plain Dart int. It exists for every
// expression of a bounded newtype and for the small ones of type int; see "Integers" in docs/subset.md.
// A character is a plain Dart int in both forms.
public sealed partial class ExpressionEmitter {
  private static readonly BigInteger LargestSmallLiteral = int.MaxValue;

  /// <summary>
  /// The value form of a literal, of arithmetic, of a length or of a conversion, or null for an
  /// expression that is not made of these.
  /// </summary>
  private DartExpr? Arithmetic(Expression expr) {
    if (TypeFacts.Newtype(expr.Type) is { } newtype) {
      return expr switch {
        ConversionExpr conversion when TypeFacts.Newtype(conversion.E.Type) == newtype => Value(conversion.E),
        ConversionExpr => Wrap(newtype, expr),
        _ when IsComputed(expr) => Wrap(newtype, expr),
        _ => null,
      };
    }

    if (TypeFacts.IsChar(expr.Type)) {
      return expr is ConversionExpr ? Plain(expr) : null;
    }

    if (!TypeFacts.IsBigInt(expr.Type)) {
      return null;
    }

    if (Literals.Integer(expr) is { } literal) {
      return DartExpr.Primary(BigLiteral(literal));
    }

    return IsSmall(expr) ? DartExpr.Primary($"BigInt.from({Native(expr).Text})")
      : expr is ConversionExpr whole ? BigSource(whole)
      : IsComputed(expr) ? Operate(expr, Value)
      : null;
  }

  /// <summary>The BigInt behind a conversion from int, nat or a real that Dafny proved to be whole.</summary>
  private DartExpr BigSource(ConversionExpr conversion) =>
    TypeFacts.IsReal(conversion.E.Type) ? Value(conversion.E).Dot("toBigInt()") : Value(conversion.E);

  private DartExpr Wrap(NewtypeDecl newtype, Expression expr) =>
    DartExpr.Primary($"{names.Of(newtype)}._({Plain(expr).Text})");

  /// <summary>
  /// The native form as a value, which is never a negative zero. Every value of a newtype and every
  /// conversion to a character comes from here.
  /// </summary>
  private DartExpr Plain(Expression expr) =>
    CanBeNegativeZero(expr) ? Native(expr).Dot(types.Runtime("withoutNegativeZero")) : Native(expr);

  /// <summary>
  /// Whether the native form can be JavaScript's negative zero. Dafny code cannot tell it from zero,
  /// but it prints as -0.0 and sorts below zero, so no value of a newtype and no character may be one.
  /// Only a product makes one: a negation is written `0 - a`, and division and remainder give plain
  /// zero. So does a conversion, unless the native form looks through it to the product.
  /// </summary>
  private bool CanBeNegativeZero(Expression expr) {
    expr = erasure.Strip(expr);
    return Literals.Integer(expr) == null && expr switch {
      ConversionExpr conversion => LooksThrough(conversion) && CanBeNegativeZero(conversion.E),
      BinaryExpr { ResolvedOp: ResolvedOp.Add } sum => CanBeNegativeZero(sum.E0) && CanBeNegativeZero(sum.E1),
      BinaryExpr { ResolvedOp: ResolvedOp.Sub } difference => CanBeNegativeZero(difference.E0),
      BinaryExpr { ResolvedOp: ResolvedOp.Mul } product =>
        CanBeNegativeZero(product.E0) || CanBeNegativeZero(product.E1)
        || !(IsNeverNegative(product.Type) || IsPositiveLiteral(product.E0) || IsPositiveLiteral(product.E1)),
      _ => false,
    };
  }

  private static bool IsNeverNegative(Type type) =>
    TypeFacts.Newtype(type) is { } newtype && NewtypeRange.Of(newtype) is { Low.Sign: >= 0 };

  private bool IsPositiveLiteral(Expression expr) => Literals.Integer(erasure.Strip(expr)) is { Sign: > 0 };

  private static string BigLiteral(BigInteger value) =>
    value.IsZero ? "BigInt.zero"
    : value.IsOne ? "BigInt.one"
    : value == 2 ? "BigInt.two"
    : BigInteger.Abs(value) <= NewtypeRange.Exact ? $"BigInt.from({IntLiteral.Of(value)})"
    : $"BigInt.parse('{value}')";

  // A literal, or an operator applied to integers of the same type.
  private static bool IsComputed(Expression expr) =>
    Literals.Integer(expr) != null
    || expr is NegationExpression
      or BinaryExpr { ResolvedOp: ResolvedOp.Add or ResolvedOp.Sub or ResolvedOp.Mul or ResolvedOp.Div or ResolvedOp.Mod };

  private DartExpr Operate(Expression expr, System.Func<Expression, DartExpr> operand) {
    if (expr is NegationExpression negation) {
      return TypeFacts.Newtype(expr.Type) == null
        ? DartExpr.Unary("-", operand(negation.E))
        : DartExpr.Binary(DartExpr.Primary("0"), "-", operand(negation.E), Emit.Binding.Additive); // see CanBeNegativeZero
    }

    var e = (BinaryExpr)expr;
    var (left, right) = (operand(e.E0), operand(e.E1));
    return e.ResolvedOp switch {
      ResolvedOp.Add => DartExpr.Binary(left, "+", right, Emit.Binding.Additive),
      ResolvedOp.Sub => DartExpr.Binary(left, "-", right, Emit.Binding.Additive),
      ResolvedOp.Mul => DartExpr.Binary(left, "*", right, Emit.Binding.Multiplicative),
      ResolvedOp.Mod => DartExpr.Binary(left, "%", right, Emit.Binding.Multiplicative),
      ResolvedOp.Div => left.Dot($"{types.Runtime("euclideanDiv")}({right.Text})"),
      _ => throw Unsupported(expr),
    };
  }

  /// <summary>The native form of an expression of a bounded newtype, or of a small one of type int.</summary>
  private DartExpr Native(Expression expr) {
    expr = erasure.Strip(expr);
    if (Literals.Integer(expr) is { } literal) {
      return new DartExpr(IntLiteral.Of(literal), literal.Sign < 0 ? Emit.Binding.Prefix : Emit.Binding.Primary);
    }

    if (Cardinality(expr) is { } collection) {
      return collection.Dot("length");
    }

    return expr switch {
      ConversionExpr conversion when LooksThrough(conversion) => Native(conversion.E),
      ConversionExpr conversion => BigSource(conversion).Dot("toInt()"),
      _ when IsComputed(expr) => Operate(expr, Native),
      _ => Value(expr),
    };
  }

  /// <summary>
  /// Whether the native form of a conversion is that of its operand, so that nothing of the conversion
  /// is left in the Dart.
  /// </summary>
  private bool LooksThrough(ConversionExpr conversion) => IsNative(conversion.E.Type) || IsSmall(conversion.E);

  /// <summary>Whether every value of the type is a Dart int: a bounded newtype or <c>char</c>.</summary>
  private static bool IsNative(Type type) => TypeFacts.Newtype(type) != null || TypeFacts.IsChar(type);

  /// <summary>Whether an expression of type int is computed exactly on native ints, on every platform.</summary>
  private bool IsSmall(Expression expr) {
    expr = erasure.Strip(expr);
    return TypeFacts.IsBigInt(expr.Type) && expr switch {
      BinaryExpr { ResolvedOp: ResolvedOp.Add or ResolvedOp.Sub } sum => IsAtom(sum.E0) && IsAtom(sum.E1),
      ConversionExpr conversion => IsNative(conversion.E.Type),
      _ => IsAtom(expr),
    };
  }

  private bool IsAtom(Expression expr) {
    expr = erasure.Strip(expr);
    return Literals.Integer(expr) is { } literal ? BigInteger.Abs(literal) <= LargestSmallLiteral : IsCardinality(expr);
  }

  private static bool IsCardinality(Expression expr) => expr is UnaryOpExpr { Op: UnaryOpExpr.Opcode.Cardinality };

  private DartExpr? Cardinality(Expression expr) =>
    expr is UnaryOpExpr { Op: UnaryOpExpr.Opcode.Cardinality } cardinality ? Value(cardinality.E) : null;

  private DartExpr Compare(BinaryExpr e, string op, Binding binds) {
    if (EmptinessTest(e) is { } test) {
      return test.Collection.Dot(test.IsEmpty ? "isEmpty" : "isNotEmpty");
    }

    var native = IsNative(e.E0.Type) || (IsSmall(e.E0) && IsSmall(e.E1));
    if (!native) {
      return DartExpr.Binary(Value(e.E0), op, Compared(e.E1, e.E0.Type), binds);
    }

    // Two extension types are unrelated to Dart, and its analyzer objects to an equality between them.
    var left = Native(e.E0);
    var unrelated = binds == Emit.Binding.Equality
      && NativeNewtype(e.E0) is { } leftType && NativeNewtype(e.E1) is { } rightType && leftType != rightType;
    return DartExpr.Binary(unrelated ? left.Dot("toInt()") : left, op, Native(e.E1), binds);
  }

  // The right side of an equality is a place with the type of the left side. Dart gives that type to a
  // shorthand that stands there itself, and not to one inside a conditional or a switch.
  private DartExpr Compared(Expression expr, Type left) =>
    Value(expr, erasure.Strip(expr) is ITEExpr or NestedMatchExpr ? null : left);

  /// <summary>The bounded newtype that the native form still has in Dart, or null when it is a plain int.</summary>
  private NewtypeDecl? NativeNewtype(Expression expr) {
    expr = erasure.Strip(expr);
    return expr is ConversionExpr conversion ? NativeNewtype(conversion.E)
      : IsComputed(expr) ? null
      : TypeFacts.Newtype(expr.Type);
  }

  /// <summary>Reads a comparison of a length with 0 or 1 that asks whether the collection is empty.</summary>
  private (DartExpr Collection, bool IsEmpty)? EmptinessTest(BinaryExpr e) {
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

    if (!IsCardinality(left) || Literals.Integer(right) is not { } bound) {
      return null;
    }

    bool? isEmpty = op switch {
      ResolvedOp.EqCommon or ResolvedOp.Le when bound.IsZero => true,
      ResolvedOp.NeqCommon or ResolvedOp.Gt when bound.IsZero => false,
      ResolvedOp.Lt when bound.IsOne => true,
      ResolvedOp.Ge when bound.IsOne => false,
      _ => null,
    };
    return isEmpty is { } answer ? (Cardinality(left)!.Value, answer) : null;
  }

  /// <summary>An index or a slice bound: a Dart int.</summary>
  private DartExpr Index(Expression expr) =>
    TypeFacts.Newtype(expr.Type) != null ? Value(expr)
    : IsSmall(expr) ? Native(expr)
    : Value(expr).Dot("toInt()");
}
