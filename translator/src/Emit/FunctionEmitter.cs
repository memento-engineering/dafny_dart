using DafnyDart.Model;

namespace DafnyDart.Emit;

/// <summary>
/// Writes a function: its signature, and its body either as one expression or as a block of finals,
/// early returns and switch statements. A tail-recursive function repeats that block in a loop, or, when
/// it walks a sequence, runs one branch for each element and the other one after the last.
/// </summary>
public sealed class FunctionEmitter {
  private readonly CompiledProgram program;
  private readonly NameTable names;
  private readonly TypeEmitter types;
  private readonly DocComments docs;

  /// <summary>Creates the emitter for one library.</summary>
  public FunctionEmitter(CompiledProgram program, NameTable names, TypeEmitter types, DocComments docs) {
    this.program = program;
    this.names = names;
    this.types = types;
    this.docs = docs;
  }

  /// <summary>Returns the top-level Dart function.</summary>
  public string Emit(Function function) {
    var body = new Body(program, names, types, function);
    var parameters = new ParameterEmitter(names, types)
      .List(function.Ins.Where(p => !p.IsGhost), p => ("", $"{types.Written(p.Type)} {names.Local(p)}"));
    return $"{Doc(function, body.IsRecursive)}{types.Written(function.ResultType)} {names.Of(function)}"
      + $"{types.Parameters(function.TypeArgs)}({parameters}) {body.Emit()}";
  }

  private string Doc(Function function, bool isRecursive) {
    var doc = docs.Of(function);
    var note = isRecursive ? "/// Recursive: a large input can overflow the stack.\n" : "";
    return doc + (doc != "" && isRecursive ? "///\n" : "") + note;
  }

  private sealed class Body {
    private readonly NameTable names;
    private readonly TypeEmitter types;
    private readonly Function function;
    private readonly Erasure erasure;
    private readonly Walk? walk;
    private readonly ExpressionEmitter expressions;

    public Body(CompiledProgram program, NameTable names, TypeEmitter types, Function function) {
      this.names = names;
      this.types = types;
      this.function = function;
      erasure = new Erasure(function);
      walk = erasure.Loop is { } loop ? Walk.Of(loop, erasure, program, names) : null;
      expressions = new ExpressionEmitter(names, types, erasure, walk);
    }

    public bool IsRecursive => erasure.IsRecursive;

    private Accumulation Accumulation => erasure.Loop?.Accumulation ?? Accumulation.None;

    public string Emit() {
      var body = function.Body!;
      return walk != null ? $"{{\n{Accumulator()}{ForIn(walk)}}}"
        : erasure.Loop != null ? $"{{\n{Accumulator()}while (true) {{\n{Statements(body, isLast: true)}}}\n}}"
        : erasure.NeedsStatements(body) ? $"{{\n{Statements(body, isLast: true)}}}"
        : $"=> {expressions.Value(body, function.ResultType).Text};";
    }

    private string ForIn(Walk walk) =>
      $"for (final {(walk.ReadsElement ? Walk.Element : "_")} in {names.Local(walk.Over)}) {{\n"
      + $"{Statements(walk.Step, isLast: true)}}}\n{Statements(walk.AtEnd, isLast: false)}";

    // Every path through the result ends in a return, or in a loop with the next step, which is why an
    // `if` needs no `else`. The last statement of a loop body is followed by the next step anyway.
    private string Statements(Expression expr, bool isLast) {
      expr = erasure.Strip(expr);
      switch (expr) {
        case LetExpr let:
          var finals = let.LHSs.Zip(let.RHSs).Where(pair => !erasure.IsDropped(pair.First))
            .Select(pair => $"final {Declared(pair.First)} = {expressions.Value(pair.Second, pair.First.Var?.Type).Text};\n");
          return string.Concat(finals) + Statements(let.Body, isLast);
        case ITEExpr conditional:
          return $"if ({expressions.Value(conditional.Test).Text}) {{\n{Statements(conditional.Thn, isLast: false)}}}\n"
            + Statements(conditional.Els, isLast);
        case NestedMatchExpr match when erasure.NeedsStatements(match):
          var cases = match.Cases
            .Select(c => $"case {expressions.Pattern(c.Pat, match.Source.Type)}:\n{Statements(c.Body, isLast: false)}");
          return $"switch ({expressions.Value(match.Source).Text}) {{\n{string.Concat(cases)}}}\n";
        case FunctionCallExpr call when erasure.Loop is { } loop && loop.IsCall(call):
          return NextStep(call) + (isLast ? "" : "continue;\n");
        case BinaryExpr when erasure.Loop?.Split(expr) is { } operands:
          return Collect(operands.Collected) + Statements(operands.Tail, isLast);
        default:
          return $"return {Result(expr)};\n";
      }
    }

    // One assignment for all parameters: Dart computes every new value before it assigns the first. The
    // sequence of a walk is not assigned, because the for-in loop moves on by itself.
    private string NextStep(FunctionCallExpr call) {
      var changed = function.Ins.Zip(call.Args)
        .Where(pair => !pair.First.IsGhost && pair.First != walk?.Over
          && !(erasure.Strip(pair.Second) is IdentifierExpr id && id.Var == pair.First))
        .Select(pair => (Name: names.Local(pair.First), Value: expressions.NewValue(pair.Second)))
        .ToList();
      return changed.Count switch {
        0 => "",
        1 => $"{changed[0].Name} = {changed[0].Value.Text};\n",
        _ => $"({string.Join(", ", changed.Select(c => c.Name))}) = ({DartExpr.List(changed.Select(c => c.Value))});\n",
      };
    }

    private string Accumulator() {
      var start = Accumulation switch {
        Accumulation.None => null,
        Accumulation.Sum or Accumulation.Difference => "BigInt.zero",
        Accumulation.Product => "BigInt.one",
        _ => TypeFacts.IsString(function.ResultType) && !types.CodePoints ? "''" : ".empty()",
      };
      return start == null ? "" : $"{types.Written(function.ResultType)} {names.Accumulator} = {start};\n";
    }

    private string Collect(Expression operand) {
      var acc = names.Accumulator;
      var value = expressions.Value(operand);
      return Accumulation switch {
        Accumulation.Product => $"{acc} *= {value.Text};\n",
        // The operand of a later step stands to the left of what the earlier ones collected.
        Accumulation.Prepend => $"{acc} = {DartExpr.Binary(value, "+", DartExpr.Primary(acc), Binding.Additive).Text};\n",
        _ => $"{acc} += {value.Text};\n",
      };
    }

    // The value of a branch without a recursive call, together with what the loop collected.
    private string Result(Expression expr) {
      if (Accumulation == Accumulation.None) {
        return expressions.Value(expr, function.ResultType).Text;
      }

      var acc = DartExpr.Primary(names.Accumulator);
      if (IsStart(expr)) {
        return acc.Text;
      }

      var value = expressions.Value(expr);
      return (Accumulation switch {
        Accumulation.Difference => DartExpr.Binary(value, "-", acc, Binding.Additive),
        Accumulation.Product => DartExpr.Binary(acc, "*", value, Binding.Multiplicative),
        Accumulation.Prepend => DartExpr.Binary(value, "+", acc, Binding.Additive),
        _ => DartExpr.Binary(acc, "+", value, Binding.Additive),
      }).Text;
    }

    // Whether a branch is the literal that the accumulator starts from, so that it adds nothing.
    private bool IsStart(Expression expr) => Accumulation switch {
      Accumulation.Sum => Literals.Integer(expr) is { IsZero: true },
      Accumulation.Product => Literals.Integer(expr) is { IsOne: true },
      Accumulation.Append or Accumulation.Prepend => expr is SeqDisplayExpr { Elements.Count: 0 }
        || expr is StringLiteralExpr literal && StringLiteral.Of(literal) == "''",
      _ => false,
    };

    private string Declared(CasePattern<BoundVar> pattern) =>
      pattern.Var != null
        ? $"{types.Derived(pattern.Var.Type)} {names.Local(pattern.Var)}"
        : $"({string.Join(", ", pattern.Arguments!.Select(a => erasure.IsDropped(a) ? "_" : Declared(a)))})";
  }
}
