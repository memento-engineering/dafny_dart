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

  /// <summary>
  /// Returns the Dart function: a top-level one, or for a function declared in a datatype a method, which
  /// is static when the Dafny says so.
  /// </summary>
  public string Emit(Function function) {
    var body = new Body(program, names, types, function);
    var parameters = new ParameterEmitter(names, types)
      .List(function.Ins.Where(p => !p.IsGhost), p => ("", $"{types.Written(p.Type)} {names.Local(p)}"));
    var modifier = Members.IsStatic(function) ? "static " : "";
    return $"{Doc(function, body.IsRecursive)}{modifier}{types.Written(function.ResultType)} {names.Of(function)}"
      + $"{types.Parameters(Members.TypeParameters(function))}({parameters}) {body.Emit()}";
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
    private readonly LocalScope scope = new();
    private readonly Walk? walk;
    private readonly ExpressionEmitter expressions;
    private readonly BlockEmitter blocks;

    public Body(CompiledProgram program, NameTable names, TypeEmitter types, Function function) {
      this.names = names;
      this.types = types;
      this.function = function;
      erasure = new Erasure(function);
      walk = erasure.Loop is { } loop ? Walk.Of(loop, erasure, program, names) : null;
      expressions = new ExpressionEmitter(names, types, erasure, scope, walk);
      blocks = new BlockEmitter(names, types, erasure, scope, expressions, Result,
        erasure.Loop is { } around ? new LoopSteps(around, NextStep, Collect) : null);
    }

    public bool IsRecursive => erasure.IsRecursive;

    private Accumulation Accumulation => erasure.Loop?.Accumulation ?? Accumulation.None;

    public string Emit() {
      var declared = function.Ins.Where(p => !p.IsGhost).Select(names.Local).Concat(function.TypeArgs.Select(names.Of));
      return scope.With(erasure.Loop is { HasAccumulator: true } ? declared.Append(names.Accumulator) : declared, Whole);
    }

    private string Whole() {
      var body = function.Body!;
      return walk != null ? $"{{\n{Accumulator()}{ForIn(walk)}}}"
        : erasure.Loop != null ? $"{{\n{Accumulator()}while (true) {{\n{blocks.Block(body, isLast: true)}}}\n}}"
        : erasure.NeedsStatements(body) ? $"{{\n{blocks.Block(body, isLast: true)}}}"
        : $"=> {expressions.Value(body, function.ResultType).Text};";
    }

    // What follows the loop stands in the block of the function, so in Dart its variables are in scope in
    // the loop too. The loop variable is in scope only in the loop.
    private string ForIn(Walk walk) => scope.With(blocks.DeclaredIn(walk.AtEnd), () => {
      var variable = walk.ReadsElement ? Walk.Element : "_";
      var step = scope.With([variable], () => blocks.Block(walk.Step, isLast: true));
      return $"for (final {variable} in {names.Local(walk.Over)}) {{\n{step}}}\n{blocks.Statements(walk.AtEnd, isLast: false)}";
    });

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
        Accumulation.Union or Accumulation.Without =>
          $"{acc} = {DartExpr.Primary(acc).Dot($"union({value.Text})").Text};\n",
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
        Accumulation.Union => acc.Dot($"union({value.Text})"),
        Accumulation.Without => value.Dot($"difference({acc.Text})"),
        _ => DartExpr.Binary(acc, "+", value, Binding.Additive),
      }).Text;
    }

    // Whether a branch is the literal that the accumulator starts from, so that it adds nothing.
    private bool IsStart(Expression expr) => Accumulation switch {
      Accumulation.Sum => Literals.Integer(expr) is { IsZero: true },
      Accumulation.Product => Literals.Integer(expr) is { IsOne: true },
      Accumulation.Append or Accumulation.Prepend => expr is SeqDisplayExpr { Elements.Count: 0 }
        || expr is StringLiteralExpr literal && StringLiteral.Of(literal) == "''",
      Accumulation.Union => expr is SetDisplayExpr { Elements.Count: 0 },
      _ => false,
    };
  }
}
