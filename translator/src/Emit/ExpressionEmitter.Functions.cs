using DafnyDart.Model;

namespace DafnyDart.Emit;

// Function values: lambdas, calls of them and named functions as values; see "Function values" in
// docs/subset.md. What a lambda returns and what a function value is given are written in full, because
// neither place is in the list under "Dot shorthands".
public sealed partial class ExpressionEmitter {
  /// <summary>
  /// A lambda that a variable stands for, as a Dart author writes it: a local function, with the result
  /// type of the variable. The analyzer reports a variable that holds a function literal.
  /// </summary>
  public string LocalFunction(IVariable variable, LambdaExpr lambda) {
    var result = TypeFacts.ArrowOf(TypeFacts.Expand(variable.Type))!.Result;
    var end = erasure.NeedsStatements(lambda.Body) ? "\n" : ";\n";
    return $"{types.Derived(result)} {names.Local(variable)}{Lambda(lambda).Text}{end}";
  }

  private DartExpr Lambda(LambdaExpr lambda) {
    var parameters = $"({string.Join(", ", lambda.BoundVars.Select(v => $"{types.Derived(v.Type)} {names.Local(v)}"))})";
    return scope.With(lambda.BoundVars.Select(names.Local), () => erasure.NeedsStatements(lambda.Body)
      ? new DartExpr($"{parameters} {{\n{LambdaBlock(lambda.Body)}}}", Emit.Binding.FunctionLiteral)
      : DartExpr.Arrow(parameters, Value(lambda.Body)));
  }

  // A lambda returns a value of its own, also inside a loop, so its block knows of no loop.
  private string LambdaBlock(Expression body) =>
    new BlockEmitter(names, types, erasure, scope, this, expr => Value(expr).Text).Block(body, isLast: true);

  private DartExpr Apply(ApplyExpr call) =>
    DartExpr.Primary($"{Value(call.Function).Tight}({Arguments(call.Args)})");

  /// <summary>A named function as a value, with the type arguments that a call would have.</summary>
  private DartExpr FunctionValue(MemberSelectExpr select, Function function) {
    var arguments = types.DerivedArguments(Members.TypeArguments(select, function));
    return Members.Receiver(select, function) is { } receiver
      ? MemberOf(receiver, names.Of(function), arguments)
      : DartExpr.Primary(names.Qualified(function) + arguments);
  }
}
