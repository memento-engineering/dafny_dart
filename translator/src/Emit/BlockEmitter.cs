using DafnyDart.Model;

namespace DafnyDart.Emit;

/// <summary>What the loop around a block writes, and no other block does.</summary>
/// <param name="Loop">The loop.</param>
/// <param name="NextStep">Writes the statements that a call of the function to itself becomes.</param>
/// <param name="Collect">Writes the statement that collects the operand beside such a call.</param>
public sealed record LoopSteps(Loop Loop, System.Func<FunctionCallExpr, string> NextStep, System.Func<Expression, string> Collect);

/// <summary>
/// Writes an expression in statement position as a Dart block: finals, local functions, early returns and switch
/// statements. See "if, let and the shape of a body" in docs/subset.md.
/// </summary>
public sealed class BlockEmitter {
  private readonly NameTable names;
  private readonly TypeEmitter types;
  private readonly Erasure erasure;
  private readonly LocalScope scope;
  private readonly ExpressionEmitter expressions;
  private readonly System.Func<Expression, string> result;
  private readonly LoopSteps? steps;

  /// <summary>
  /// Creates the emitter for blocks in which <paramref name="result"/> writes the value of a returned
  /// expression. Without <paramref name="steps"/> no expression is a step of a loop, so every path through
  /// a block ends in a return.
  /// </summary>
  public BlockEmitter(NameTable names, TypeEmitter types, Erasure erasure, LocalScope scope, ExpressionEmitter expressions,
    System.Func<Expression, string> result, LoopSteps? steps = null) {
    this.names = names;
    this.types = types;
    this.erasure = erasure;
    this.scope = scope;
    this.expressions = expressions;
    this.result = result;
    this.steps = steps;
  }

  /// <summary>
  /// The statements of a Dart block of their own. <paramref name="isLast"/> says that the block is the
  /// whole body of a loop, or of a function.
  /// </summary>
  public string Block(Expression expr, bool isLast) => scope.With(DeclaredIn(expr), () => Statements(expr, isLast));

  /// <summary>
  /// The variables that <see cref="Statements"/> declares directly in the block, and not in a block inside it.
  /// </summary>
  public IEnumerable<string> DeclaredIn(Expression expr) {
    expr = erasure.Strip(expr);
    return expr switch {
      LetExpr let => let.LHSs.Where(pattern => !erasure.IsDropped(pattern)).SelectMany(Bound).Concat(DeclaredIn(let.Body)),
      ITEExpr conditional => DeclaredIn(conditional.Els),
      BinaryExpr when steps?.Loop.Split(expr) is { } operands => DeclaredIn(operands.Tail),
      _ => [],
    };
  }

  private IEnumerable<string> Bound(CasePattern<BoundVar> pattern) =>
    pattern.Var != null
      ? [names.Local(pattern.Var)]
      : pattern.Arguments!.Where(argument => !erasure.IsDropped(argument)).SelectMany(Bound);

  /// <summary>
  /// The statements for an expression. Every path through them ends in a return, or in a loop with the
  /// next step, which is why an `if` needs no `else`. The last statement of a loop body is followed by the
  /// next step anyway.
  /// </summary>
  public string Statements(Expression expr, bool isLast) {
    expr = erasure.Strip(expr);
    switch (expr) {
      case LetExpr let:
        var declarations = let.LHSs.Zip(let.RHSs).Where(pair => !erasure.IsDropped(pair.First))
          .Select(pair => Declaration(pair.First, pair.Second));
        return string.Concat(declarations) + Statements(let.Body, isLast);
      case ITEExpr conditional:
        return $"if ({expressions.Value(conditional.Test).Text}) {{\n{Block(conditional.Thn, isLast: false)}}}\n"
          + Statements(conditional.Els, isLast);
      case NestedMatchExpr match when erasure.NeedsStatements(match):
        var cases = match.Cases
          .Select(c => $"case {expressions.Pattern(c.Pat, match.Source.Type)}:\n"
            + scope.With(expressions.Bound(c.Pat), () => Block(c.Body, isLast: false)));
        return $"switch ({expressions.Value(match.Source).Text}) {{\n{string.Concat(cases)}}}\n";
      case FunctionCallExpr call when steps != null && steps.Loop.IsCall(call):
        return steps.NextStep(call) + (isLast ? "" : "continue;\n");
      case BinaryExpr when steps?.Loop.Split(expr) is { } operands:
        return steps.Collect(operands.Collected) + Statements(operands.Tail, isLast);
      default:
        return $"return {result(expr)};\n";
    }
  }

  private string Declaration(CasePattern<BoundVar> pattern, Expression value) =>
    pattern.Var is { } variable && erasure.Strip(value) is LambdaExpr lambda
      ? expressions.LocalFunction(variable, lambda)
      : $"final {Declared(pattern)} = {expressions.Value(value, pattern.Var?.Type).Text};\n";

  private string Declared(CasePattern<BoundVar> pattern) =>
    pattern.Var != null
      ? $"{types.Derived(pattern.Var.Type)} {names.Local(pattern.Var)}"
      : $"({string.Join(", ", pattern.Arguments!.Select(a => erasure.IsDropped(a) ? "_" : Declared(a)))})";
}
