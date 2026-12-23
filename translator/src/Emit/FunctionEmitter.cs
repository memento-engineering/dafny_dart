using DafnyDart.Model;

namespace DafnyDart.Emit;

/// <summary>
/// Writes a function: its signature, and its body either as one expression or as a block of finals,
/// early returns and switch statements.
/// </summary>
public sealed class FunctionEmitter {
  private readonly NameTable names;
  private readonly TypeEmitter types;
  private readonly DocComments docs;

  /// <summary>Creates the emitter for one library.</summary>
  public FunctionEmitter(NameTable names, TypeEmitter types, DocComments docs) {
    this.names = names;
    this.types = types;
    this.docs = docs;
  }

  /// <summary>Returns the top-level Dart function.</summary>
  public string Emit(Function function) {
    var body = new Body(names, types, function.Body!);
    var parameters = function.Ins.Where(p => !p.IsGhost).Select(p => $"{types.Written(p.Type)} {names.Local(p)}");
    return $"{docs.Of(function)}{types.Written(function.ResultType)} {names.Of(function)}"
      + $"{TypeEmitter.Parameters(function.TypeArgs)}({string.Join(", ", parameters)}) {body.Emit()}";
  }

  private sealed class Body {
    private readonly NameTable names;
    private readonly TypeEmitter types;
    private readonly Expression body;
    private readonly Erasure erasure;
    private readonly ExpressionEmitter expressions;

    public Body(NameTable names, TypeEmitter types, Expression body) {
      this.names = names;
      this.types = types;
      this.body = body;
      erasure = new Erasure(body);
      expressions = new ExpressionEmitter(names, types, erasure);
    }

    public string Emit() =>
      erasure.NeedsStatements(body) ? $"{{\n{Statements(body)}}}" : $"=> {expressions.Value(body).Text};";

    // Every path through the result ends in a return, which is why an `if` needs no `else`.
    private string Statements(Expression expr) {
      expr = erasure.Strip(expr);
      switch (expr) {
        case LetExpr let:
          var finals = let.LHSs.Zip(let.RHSs).Where(pair => !erasure.IsDropped(pair.First))
            .Select(pair => $"final {Binding(pair.First)} = {expressions.Value(pair.Second).Text};\n");
          return string.Concat(finals) + Statements(let.Body);
        case ITEExpr conditional:
          return $"if ({expressions.Value(conditional.Test).Text}) {{\n{Statements(conditional.Thn)}}}\n"
            + Statements(conditional.Els);
        case NestedMatchExpr match when erasure.NeedsStatements(match):
          var cases = match.Cases.Select(c => $"case {expressions.Pattern(c.Pat, match.Source.Type)}:\n{Statements(c.Body)}");
          return $"switch ({expressions.Value(match.Source).Text}) {{\n{string.Concat(cases)}}}\n";
        default:
          return $"return {expressions.Value(expr).Text};\n";
      }
    }

    private string Binding(CasePattern<BoundVar> pattern) =>
      pattern.Var != null
        ? $"{types.Derived(pattern.Var.Type)} {names.Local(pattern.Var)}"
        : $"({string.Join(", ", pattern.Arguments!.Select(a => erasure.IsDropped(a) ? "_" : Binding(a)))})";
  }
}
