namespace DafnyDart.Model;

/// <summary>
/// The Dart name of every declaration of the library, and the rule for local names, which depends on
/// them. The checker fills the table and refuses collisions; the emitter only reads it.
/// </summary>
public sealed class NameTable {
  private readonly CompiledProgram program;
  private readonly Dictionary<Declaration, string> names = [];
  private readonly Dictionary<string, Declaration> topLevel = [];
  private readonly HashSet<IVariable> closureParameters = [];

  /// <summary>
  /// Creates an empty table for the library of <paramref name="program"/>, which decides which names
  /// are private and whether <c>ValueString</c> is a name that Dart needs.
  /// </summary>
  public NameTable(CompiledProgram program) => this.program = program;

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

  /// <summary>
  /// Records the name of a function declared in a datatype, which only the class of the datatype has.
  /// </summary>
  public void AddMember(Function function, string name) => names[function] = name;

  /// <summary>Records that a variable becomes the parameter of a Dart closure, which has a rule of its own.</summary>
  public void AddClosureParameter(IVariable variable) => closureParameters.Add(variable);

  /// <summary>Whether the library has a top-level declaration of this Dart name.</summary>
  public bool IsTopLevel(string name) => TopLevel(name) != null;

  /// <summary>The top-level declaration of the library that has this Dart name, or null.</summary>
  public Declaration? TopLevel(string name) => topLevel.GetValueOrDefault(name);

  /// <summary>
  /// The Dart name of a function, a type, the class of a constructor or, both unqualified, an enum value
  /// or a method.
  /// </summary>
  public string Of(Declaration declaration) =>
    names.TryGetValue(declaration, out var name)
      ? name
      : throw new RefusalException(declaration.Origin, $"name '{declaration.Name}'",
        "the translator has no Dart name for this declaration");

  /// <summary>The Dart name of a type parameter.</summary>
  public string Of(TypeParameter parameter) => NameRules.Plain(parameter.Name, program.CodePoints);

  /// <summary>The Dart shape of a datatype of the library.</summary>
  public DatatypeShape ShapeOf(DatatypeDecl datatype) => program.ShapeOf(datatype);

  /// <summary>Whether Dart callers get the name of a datatype and nothing inside it.</summary>
  public bool IsProvidedOnly(DatatypeDecl datatype) => program.IsProvidedOnly(datatype);

  /// <summary>
  /// The Dart name of a field of a datatype. A field of a datatype that is only provided is private to
  /// the library.
  /// </summary>
  public string Field(DatatypeDecl datatype, Formal field) =>
    (IsProvidedOnly(datatype) ? "_" : "") + FieldArgument(field);

  /// <summary>
  /// The name of a field as a named argument of its constructor. For a private field Dart takes the
  /// name without the underscore.
  /// </summary>
  public string FieldArgument(Formal field) => NameRules.Field(field.Name, program.CodePoints);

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
      ? NameRules.ClosureParameter(variable.Name, program.CodePoints)
      : NameRules.Plain(variable.Name, program.CodePoints));
  }

  /// <summary>
  /// The Dart name of the variable in which a loop collects the operands around its recursive calls.
  /// It follows the rule for a variable that the author named <c>acc</c>.
  /// </summary>
  public string Accumulator => Free(NameRules.Plain("acc", program.CodePoints));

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

  /// <summary>An enum value and a method with their class in front; any other name as it is.</summary>
  public string Qualified(Declaration declaration) => Qualified(declaration, Of(declaration));

  private string Qualified(Declaration declaration, string name) =>
    declaration switch {
      DatatypeCtor { EnclosingDatatype: { } owner } when ShapeOf(owner) == DatatypeShape.Enum => $"{Of(owner)}.{name}",
      Function function when Members.DatatypeOf(function) is { } owner => $"{Of(owner)}.{name}",
      _ => name,
    };
}
