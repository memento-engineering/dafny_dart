using DafnyDart.Model;

namespace DafnyDart.Emit;

/// <summary>
/// Writes the parameters of a function and of a constructor: positional, optional or named as the
/// Dafny declares them. The checker refused every order that Dart does not have.
/// </summary>
public sealed class ParameterEmitter {
  private readonly NameTable names;
  private readonly TypeEmitter types;

  /// <summary>Creates the emitter for one library.</summary>
  public ParameterEmitter(NameTable names, TypeEmitter types) {
    this.names = names;
    this.types = types;
  }

  /// <summary>
  /// The list between the parentheses, for the parameters that are not ghost.
  /// <paramref name="declare"/> gives what comes in front of a parameter and the parameter itself.
  /// </summary>
  public string List(IEnumerable<Formal> formals, System.Func<Formal, (string Before, string Parameter)> declare) {
    var parameters = formals.ToList();
    var required = parameters.TakeWhile(p => !p.IsNameOnly && p.DefaultValue == null).ToList();
    var rest = parameters.Skip(required.Count).ToList();
    var isNamed = rest.Any(p => p.IsNameOnly);
    // A doc comment needs a line of its own; `dart format` joins the lines that have none.
    var optional = rest.Count == 0
      ? Enumerable.Empty<string>()
      : [$"{(isNamed ? "{" : "[")}\n{string.Join(",\n", rest.Select(Declare))}\n{(isNamed ? "}" : "]")}"];
    return string.Join(",\n", required.Select(Declare).Concat(optional));

    string Declare(Formal formal) {
      var (before, parameter) = declare(formal);
      return formal.DefaultValue is { } value
        ? $"{before}{parameter} = {new ExpressionEmitter(names, types, new Erasure(value), new LocalScope()).Default(value, formal.Type)}"
        : $"{before}{(formal.IsNameOnly ? "required " : "")}{parameter}";
    }
  }
}
