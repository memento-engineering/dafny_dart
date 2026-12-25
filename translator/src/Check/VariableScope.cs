using DafnyDart.Model;

namespace DafnyDart.Check;

/// <summary>
/// The compiled variables of one function. It refuses a variable with the name of another one in
/// scope, and two variables of the function that would get one Dart name.
/// </summary>
public sealed class VariableScope {
  private readonly NameTable names;
  private readonly Refusals refusals;
  private readonly HashSet<string> typeParameters;
  private readonly Dictionary<string, string> dafnyNames = [];
  private readonly List<string> inScope = [];
  private readonly string? accumulator;

  /// <summary>
  /// Creates the scope of a function with the type parameters it can name and its compiled parameters. The variable
  /// that a loop collects in is a variable of the function too.
  /// </summary>
  public VariableScope(Function function, NameTable names, Refusals refusals, bool hasAccumulator) {
    this.names = names;
    this.refusals = refusals;
    typeParameters = Members.TypeParametersInScope(function).Select(names.Of).ToHashSet();
    if (hasAccumulator) {
      accumulator = names.Accumulator;
      if (names.IsTopLevel(accumulator) || typeParameters.Contains(accumulator)) {
        refusals.Add(function.NameNode.Origin, $"name '{accumulator}'",
          $"the loop of '{function.Name}' needs it for the variable it collects in, and a declaration has it; rename the declaration");
      }
    }

    foreach (var parameter in function.Ins.Where(p => !p.IsGhost)) {
      Declare(parameter);
    }
  }

  /// <summary>How many variables are in scope; hand it to <see cref="Leave"/> to close what was opened since.</summary>
  public int Enter() => inScope.Count;

  /// <summary>Closes the scopes opened since <paramref name="mark"/>.</summary>
  public void Leave(int mark) => inScope.RemoveRange(mark, inScope.Count - mark);

  /// <summary>Brings a variable into scope. A ghost variable and a wildcard have no Dart name to clash.</summary>
  public void Declare(IVariable variable) {
    if (variable.IsGhost || NameTable.IsWildcard(variable)) {
      return;
    }

    if (NameRules.Problem(variable.Name) is { } problem) {
      refusals.Add(variable.Origin, $"name '{variable.Name}'", problem);
      return;
    }

    var name = names.Local(variable);
    if (inScope.Contains(variable.Name)) {
      refusals.Add(variable.Origin, $"variable '{variable.Name}'",
        "it has the name of another variable in scope, which Dart does not allow; rename one");
    } else if (name == accumulator) {
      refusals.Add(variable.Origin, $"name '{name}'",
        "the loop that the function becomes needs it for the variable it collects in; rename the variable");
    } else if (names.IsTopLevel(name)) {
      RefuseName(variable, name, "a declaration of the library");
    } else if (typeParameters.Contains(name)) {
      RefuseName(variable, name, "a type parameter");
    } else if (dafnyNames.TryGetValue(name, out var other) && other != variable.Name) {
      RefuseName(variable, name, $"'{other}'");
    }

    dafnyNames.TryAdd(name, variable.Name);
    inScope.Add(variable.Name);
  }

  private void RefuseName(IVariable variable, string name, string other) =>
    refusals.Add(variable.Origin, $"name '{name}'",
      $"the variable '{variable.Name}' and {other} would both have this name in Dart; rename one");
}
