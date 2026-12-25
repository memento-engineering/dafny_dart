using DafnyDart.Model;

namespace DafnyDart.Emit;

// The patterns of match.
public sealed partial class ExpressionEmitter {
  /// <summary>The Dart pattern for a Dafny pattern on a value of the given type.</summary>
  public string Pattern(ExtendedPattern pattern, Type type) => Pattern(pattern, type, type);

  /// <summary>The Dart names of the variables that the Dart pattern binds.</summary>
  public IEnumerable<string> Bound(ExtendedPattern pattern) => pattern switch {
    DisjunctivePattern either => either.Alternatives.SelectMany(Bound),
    IdPattern { Ctor: { } ctor, Arguments: { } arguments } =>
      ctor.Formals.Zip(arguments).Where(pair => !pair.First.IsGhost).SelectMany(pair => Bound(pair.Second)),
    IdPattern { Arguments: null, ResolvedLit: null, Ctor: null } binder when IsBinding(binder) => [names.Local(binder.BoundVar!)],
    _ => [],
  };

  // The place is the type that decides whether an enum value is written short. It differs from the type
  // of the value for a field that is declared with a type parameter.
  private string Pattern(ExtendedPattern pattern, Type type, Type place) {
    switch (pattern) {
      case DisjunctivePattern either:
        return string.Join(" || ", either.Alternatives.Select(alternative => Pattern(alternative, type, place)));
      case LitPattern { OptimisticallyDesugaredLit: StringLiteralExpr literal } when !types.CodePoints:
        return StringLiteral.Of(literal);
      case LitPattern { OptimisticallyDesugaredLit: CharLiteralExpr literal }:
        return CharLiteral.Of(literal);
      case LitPattern { OptimisticallyDesugaredLit.Value: bool value }:
        return value ? "true" : "false";
      case LitPattern { OptimisticallyDesugaredLit.Value: BigInteger value } when TypeFacts.Newtype(type) != null:
        return IntLiteral.Of(value);
      case IdPattern { Arguments: null, ResolvedLit: null, Ctor: null } binder:
        return IsBinding(binder) ? $"final {names.Local(binder.BoundVar!)}" : "_";
      case IdPattern { Ctor: { } ctor, Arguments: not null } constructor:
        return Constructor(constructor, ctor, type, place);
      default:
        throw new RefusalException(pattern.Origin, $"pattern of kind {pattern.GetType().Name}",
          "the translator has no Dart for it");
    }
  }

  private string Constructor(IdPattern pattern, DatatypeCtor ctor, Type type, Type place) {
    var datatype = ctor.EnclosingDatatype!;
    var typeArguments = TypeParameter.SubstitutionMap(datatype.TypeArgs, type.NormalizeExpand().TypeArgs);
    var fields = ctor.Formals.Zip(pattern.Arguments!).Where(pair => !pair.First.IsGhost)
      .Select(pair => (Field: pair.First, Pattern: pair.Second, Type: pair.First.Type.Subst(typeArguments)));
    if (datatype is TupleTypeDecl) {
      return $"({string.Join(", ", fields.Select(f => Pattern(f.Pattern, f.Type)))})";
    }

    var shape = names.ShapeOf(datatype);
    if (shape == DatatypeShape.Enum) {
      return EnumValue(ctor, place);
    }

    var arguments = fields.Where(f => !MatchesAnything(f.Pattern)).Select(f => {
      var field = names.Field(datatype, f.Field);
      var inner = Pattern(f.Pattern, f.Type, f.Field.Type);
      return inner == $"final {field}" ? $":{inner}" : $"{field}: {inner}";
    });
    return $"{names.Of(shape == DatatypeShape.Record ? datatype : ctor)}({string.Join(", ", arguments)})";
  }

  private bool IsBinding(IdPattern pattern) =>
    pattern.BoundVar is { } variable && !NameTable.IsWildcard(variable) && erasure.IsUsed(variable);

  // Neither binds a variable nor can fail, so an object pattern can leave it out.
  private bool MatchesAnything(ExtendedPattern pattern) => pattern is IdPattern id && (
    id.Ctor != null
      ? id.Ctor.EnclosingDatatype!.Ctors.Count == 1
        && id.Ctor.Formals.Zip(id.Arguments!).All(pair => pair.First.IsGhost || MatchesAnything(pair.Second))
      : id.ResolvedLit == null && !IsBinding(id));
}
