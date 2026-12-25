namespace DafnyDart.Model;

/// <summary>
/// The Dart name of every declaration of the library, and the rule for local names, which depends on
/// them. The checker fills the table and refuses collisions; the emitter only reads it.
/// </summary>
public sealed class NameTable {
  private readonly Dictionary<Declaration, string> names = [];
  private readonly Dictionary<string, Declaration> topLevel = [];
  private readonly HashSet<IVariable> closureParameters = [];
  private readonly bool codePoints;

  /// <summary>
  /// Creates an empty table for a library whose strings are as <paramref name="codePoints"/> says,
  /// which decides whether <c>ValueString</c> is a name that Dart needs.
  /// </summary>
  public NameTable(bool codePoints) => this.codePoints = codePoints;

  /// <summary>
  /// Gives a declaration a name of the library, and returns the declaration that already has that
  /// name, or null when the name was free.
  /// </summary>
  public Declaration? AddTopLevel(Declaration declaration, string name) {
    if (topLevel.TryGetValue(name, out var other)) {
      return other;
    }

    names[declaration] = name;
    topLevel[name] = declaration;
    return null;
  }

  /// <summary>Records the name of an enum value, which is qualified by its enum wherever it is used.</summary>
  public void AddEnumValue(DatatypeCtor ctor, string name) => names[ctor] = name;

  /// <summary>Records that a variable becomes the parameter of a Dart closure, which has a rule of its own.</summary>
  public void AddClosureParameter(IVariable variable) => closureParameters.Add(variable);

  /// <summary>Whether the library has a top-level declaration of this Dart name.</summary>
  public bool IsTopLevel(string name) => topLevel.ContainsKey(name);

  /// <summary>
  /// The Dart name of a function, a type, the class of a constructor or an enum value (unqualified).
  /// </summary>
  public string Of(Declaration declaration) =>
    names.TryGetValue(declaration, out var name)
      ? name
      : throw new RefusalException(declaration.Origin, $"name '{declaration.Name}'",
        "the translator has no Dart name for this declaration");

  /// <summary>The Dart name of a type parameter.</summary>
  public string Of(TypeParameter parameter) => NameRules.Plain(parameter.Name, codePoints);

  /// <summary>The Dart name of a datatype field.</summary>
  public string Field(Formal field) => NameRules.Field(field.Name, codePoints);

  /// <summary>
  /// The Dart name of a parameter, let variable, pattern variable or quantifier variable. One that
  /// would hide a declaration of the library gets a trailing underscore. Dafny's name for a variable
  /// written `_` starts with an underscore, and stays `_`.
  /// </summary>
  public string Local(IVariable variable) {
    if (IsWildcard(variable)) {
      return "_";
    }

    return Free(closureParameters.Contains(variable)
      ? NameRules.ClosureParameter(variable.Name, codePoints)
      : NameRules.Plain(variable.Name, codePoints));
  }

  /// <summary>
  /// The Dart name of the variable in which a loop collects the operands around its recursive calls.
  /// It follows the rule for a variable that the author named <c>acc</c>.
  /// </summary>
  public string Accumulator => Free(NameRules.Plain("acc", codePoints));

  private string Free(string name) => IsTopLevel(name) ? name + "_" : name;

  /// <summary>Whether the author wrote `_` instead of a name.</summary>
  public static bool IsWildcard(IVariable variable) => variable.Name.StartsWith('_');

  /// <summary>
  /// Every Dafny name that a doc comment may refer to, with the Dart reference it stands for. A name
  /// that several declarations have is left out.
  /// </summary>
  public IReadOnlyDictionary<string, string> DocReferences() =>
    names
      .Select(entry => (entry.Key.Name, Dart: Qualified(entry.Key, entry.Value)))
      .GroupBy(entry => entry.Name)
      .Where(group => group.Count() == 1)
      .ToDictionary(group => group.Key, group => group.Single().Dart);

  /// <summary>An enum value with its enum in front; any other name as it is.</summary>
  public string Qualified(Declaration declaration) => Qualified(declaration, Of(declaration));

  private string Qualified(Declaration declaration, string name) =>
    declaration is DatatypeCtor ctor && Datatypes.ShapeOf(ctor.EnclosingDatatype!) == DatatypeShape.Enum
      ? $"{Of(ctor.EnclosingDatatype!)}.{name}"
      : name;
}
