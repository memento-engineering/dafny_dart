using DafnyDart.Model;

namespace DafnyDart.Emit;

// Strings, sequences, sets and maps, and the comprehensions over them.
public sealed partial class ExpressionEmitter {
  private DartExpr String(StringLiteralExpr literal, Type? place) {
    var text = StringLiteral.Of(literal);
    return text == "''" ? EmptyString(place)
      : DartExpr.Primary(types.CodePoints ? $"{types.Runtime("ValueString")}({text})" : text);
  }

  /// <summary>The empty string, which the Dafny writes as a literal or as an empty sequence display.</summary>
  private DartExpr EmptyString(Type? place) =>
    DartExpr.Primary(!types.CodePoints ? "''"
      : place != null && TypeFacts.IsString(place) && !inFull ? ".empty()"
      : $"{types.Runtime("ValueString")}.empty()");

  private DartExpr Display(Expression expr, Type? place) {
    if (expr is SeqDisplayExpr { Elements.Count: 0 } && TypeFacts.IsString(expr.Type)) {
      return EmptyString(place);
    }

    if (expr is SeqDisplayExpr text && TypeFacts.IsString(expr.Type)) {
      return DartExpr.Primary($"{types.Runtime("ValueString")}.fromCodePoints([{Arguments(text.Elements)}])");
    }

    var isShort = (expr, place?.NormalizeExpand()) is
      (SeqDisplayExpr { Elements.Count: 0 }, SeqType)
      or (SetDisplayExpr { Elements.Count: 0 }, SetType)
      or (MapDisplayExpr { Elements.Count: 0 }, MapType);
    if (isShort && !inFull) {
      return DartExpr.Primary(".empty()");
    }

    var type = types.Derived(expr.Type);
    var (count, elements) = expr switch {
      SeqDisplayExpr seq => (seq.Elements.Count, $"[{Arguments(seq.Elements)}]"),
      SetDisplayExpr set => (set.Elements.Count, $"[{Arguments(set.Elements)}]"),
      MapDisplayExpr map => (map.Elements.Count,
        $"{{{DartExpr.Entries(map.Elements.Select(e => (Value(e.A), Value(e.B))))}}}"),
      _ => throw Unsupported(expr),
    };
    return DartExpr.Primary(count == 0 ? $"{type}.empty()" : $"{type}({elements})");
  }

  private DartExpr Select(SeqSelectExpr select) {
    if (walk?.IsElement(select) == true) {
      return DartExpr.Primary(Walk.Element);
    }

    var collection = Value(select.Seq);
    if (select.Seq.Type.AsMapType != null) {
      return DartExpr.Primary($"{collection.Tight}[{Value(select.E0!).Text}]");
    }

    if (select.SelectOne) {
      return DartExpr.Primary($"{collection.Tight}[{Index(select.E0!).Text}]");
    }

    var start = select.E0 == null ? DartExpr.Primary("0") : Index(select.E0);
    return collection.Dot($"sublist({DartExpr.List(select.E1 == null ? [start] : [start, Index(select.E1)])})");
  }

  private DartExpr Update(SeqUpdateExpr update) =>
    update.Seq.Type.AsMapType != null
      ? Value(update.Seq).Dot($"withEntry({Arguments([update.Index, update.Value])})")
      : throw Unsupported(update);

  /// <summary>The membership test behind both <c>in</c> and <c>!in</c>.</summary>
  private DartExpr Contains(BinaryExpr e) =>
    Value(e.E1).Dot($"{(e.E1.Type.AsMapType != null ? "containsKey" : "contains")}({Value(e.E0).Text})");

  /// <summary>What a bound variable is drawn from; a map stands for its keys.</summary>
  private DartExpr Source(CollectionRange range) =>
    range.Source.Type.AsMapType != null ? Value(range.Source).Dot("keys") : Value(range.Source);

  private DartExpr Quantifier(QuantifierExpr quantifier) {
    if (CollectionRange.Of(quantifier) is not { Conditions.Count: 0 } range) {
      throw Unsupported(quantifier);
    }

    var method = quantifier switch {
      ForallExpr => "every",
      ExistsExpr => "any",
      _ => throw Unsupported(quantifier),
    };
    var variable = names.Local(range.Variable);
    var term = scope.With([variable], () => Value(quantifier.Term));
    return Source(range).Dot($"{method}(({variable}) => {term.Text})");
  }

  private DartExpr Comprehension(SetComprehension comprehension) {
    if (CollectionRange.Of(comprehension) is not { } range) {
      throw Unsupported(comprehension);
    }

    var variable = erasure.IsUsed(range.Variable) ? names.Local(range.Variable) : "_";
    var element = scope.With([variable], () => (range.Conditions.Count == 0
      ? ""
      : $"if ({range.Conditions.Select(Value).Aggregate((a, b) => DartExpr.Binary(a, "&&", b, Emit.Binding.And)).Text}) ")
      + Value(comprehension.Term).Text);
    return DartExpr.Primary($"{types.Derived(comprehension.Type)}([for (final {variable} in {Source(range).Text}) {element}])");
  }
}
