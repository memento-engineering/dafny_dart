namespace DafnyDart.Model;

/// <summary>How one Dafny name becomes one Dart name, before anything else is known.</summary>
public static class NameRules {
  private static readonly HashSet<string> Avoided = [
    // Reserved words.
    "assert", "break", "case", "catch", "class", "const", "continue", "default", "do", "else", "enum",
    "extends", "false", "final", "finally", "for", "if", "in", "is", "new", "null", "rethrow", "return",
    "super", "switch", "this", "throw", "true", "try", "var", "void", "while", "with",
    // Built-in identifiers and contextual words. `get` is not here: Dart takes it as an ordinary name
    // for everything but a type, and the cases maps and naming_members pin it.
    "abstract", "as", "covariant", "deferred", "dynamic", "export", "extension", "external", "factory",
    "Function", "implements", "import", "interface", "late", "library", "mixin", "operator", "part",
    "required", "set", "static", "typedef", "await", "yield", "when",
    // Names the generated code uses.
    "Object", "String", "BigInt", "bool", "int", "RangeError", "override", "ValueSeq", "ValueSet",
    "ValueMap", "Rational", "EuclideanInt", "EuclideanBigInt", "NegativeZeroInt",
  ];

  // The types of dart:core that a Dafny author would write as a variable, and that are not avoided above.
  private static readonly HashSet<string> LowercaseTypes = ["double", "num", "pragma"];

  private static readonly HashSet<string> ObjectMembers = ["hashCode", "runtimeType", "toString", "noSuchMethod"];

  // What every Dart enum already declares; a value of that name would not compile.
  private static readonly HashSet<string> EnumMembers = ["values", "index", .. ObjectMembers];

  /// <summary>Lowers the leading capitals: <c>ForceOf</c> is <c>forceOf</c>, <c>URLOf</c> is <c>urlOf</c>.</summary>
  public static string LowerCamel(string name) {
    var run = name.TakeWhile(char.IsAsciiLetterUpper).Count();
    if (run > 1 && run < name.Length && char.IsAsciiLetterLower(name[run])) {
      run--; // the last capital starts the next word
    }

    return name[..run].ToLowerInvariant() + name[run..];
  }

  /// <summary>
  /// The name of a function, before the names Dart needs are taken out. A Dart library with a
  /// top-level <c>main</c> is a program, and the analyzer holds its parameters to that.
  /// </summary>
  public static string Function(string name) => LowerCamel(name) is var dart && dart == "main" ? "main_" : dart;

  /// <summary>
  /// Whether no type of the library can have this Dart name. A field of type <c>get</c> reads as a
  /// getter, and a top-level <c>main</c> must be a function. The rest are names that generated
  /// classes declare or inherit, and there the member would hide the type: the parameter of
  /// <c>==</c>, the parameter and the field of a bounded newtype, the list of an enum's values, and
  /// the members of every object.
  /// </summary>
  public static bool IsNoTypeName(string name) =>
    name is "get" or "main" or "other" or "value" or "_value" or "values" || IsObjectMember(name);

  /// <summary>Why no Dart name can be made from a Dafny name, or null when one can.</summary>
  public static string? Problem(string name) =>
    name.Contains('?') ? "a Dart name cannot contain a question mark"
    : name.Length > 0 && char.IsAsciiDigit(name[0]) ? "a Dart name cannot start with a digit"
    : null;

  /// <summary>
  /// The name of a type, function, parameter or variable, moved off the names Dart needs. The
  /// generated code uses <c>ValueString</c> only when <paramref name="codePoints"/> is true, so only
  /// then is that one of them.
  /// </summary>
  public static string Plain(string name, bool codePoints) {
    var dart = name.Replace("'", "Prime");
    return Avoided.Contains(dart) || (codePoints && dart == "ValueString") ? dart + "_" : dart;
  }

  /// <summary>
  /// The name of a closure's parameter. It has no type in front of it, so <c>(num) => ...</c> reads
  /// as a parameter of type <c>num</c>, and the analyzer reports it.
  /// </summary>
  public static string ClosureParameter(string name, bool codePoints) =>
    Plain(name, codePoints) is var dart && LowercaseTypes.Contains(dart) ? dart + "_" : dart;

  /// <summary>The name of a datatype field.</summary>
  public static string Field(string name, bool codePoints) {
    var dart = Plain(name, codePoints);
    return IsObjectMember(dart) ? dart + "_" : dart;
  }

  /// <summary>Whether every Dart object has a member of this name.</summary>
  public static bool IsObjectMember(string name) => ObjectMembers.Contains(name);

  /// <summary>Whether a Dart enum cannot have a value of this name.</summary>
  public static bool IsEnumMember(string name) => EnumMembers.Contains(name);
}
