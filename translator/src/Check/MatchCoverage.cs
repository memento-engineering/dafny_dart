using DafnyDart.Model;

namespace DafnyDart.Check;

/// <summary>
/// Finds a value that no case of a match covers. Dafny accepts a match with a missing case when it
/// can prove that the case never happens; Dart cannot know that. The answer comes from the patterns
/// alone, so it does not depend on whether the program was verified in this run.
/// </summary>
public static class MatchCoverage {
  /// <summary>
  /// Returns null when the patterns cover the type, and otherwise what is missing, as in
  /// <c>constructor 'Broken'</c>.
  /// </summary>
  public static string? Missing(Type type, IEnumerable<ExtendedPattern> patterns) =>
    Missing([type], patterns.SelectMany(Alternatives).Select(p => new List<ExtendedPattern?> { p }).ToList());

  // Each row is one case and each column one position of the value. A null pattern covers everything.
  private static string? Missing(List<Type> types, List<List<ExtendedPattern?>> rows) {
    if (rows.Count == 0) {
      return "every other value";
    }

    if (types.Count == 0) {
      return null;
    }

    var type = types[0];
    var rest = types[1..];
    var otherwise = rows.Where(row => CoversAll(row[0])).Select(row => row[1..]).ToList();
    if (type.NormalizeExpand() is UserDefinedType { ResolvedClass: DatatypeDecl datatype } user) {
      return MissingConstructor(datatype, user, rest, rows);
    }

    if (type.IsBoolType) {
      foreach (var value in new[] { true, false }) {
        var covered = rows.Where(row => CoversAll(row[0]) || Literal(row[0]) is bool b && b == value).ToList();
        if (covered.Count == 0) {
          return value ? "value true" : "value false";
        }

        if (Missing(rest, covered.Select(row => row[1..]).ToList()) is { } missing) {
          return missing;
        }
      }

      return null;
    }

    // Literals of any other type never cover it, and each literal needs the other columns covered too.
    foreach (var literal in rows.Select(row => Literal(row[0])).Where(l => l != null).Distinct().ToList()) {
      var covered = rows.Where(row => CoversAll(row[0]) || Equals(Literal(row[0]), literal)).Select(row => row[1..]).ToList();
      if (Missing(rest, covered) is { } missing) {
        return missing;
      }
    }

    return Missing(rest, otherwise);
  }

  private static string? MissingConstructor(DatatypeDecl datatype, UserDefinedType type, List<Type> rest,
    List<List<ExtendedPattern?>> rows) {
    var typeArguments = TypeParameter.SubstitutionMap(datatype.TypeArgs, type.TypeArgs);
    if (rows.All(row => CoversAll(row[0]))) {
      return Missing(rest, rows.Select(row => row[1..]).ToList());
    }

    foreach (var ctor in datatype.Ctors) {
      var fields = ctor.Formals.Select((field, index) => (field, index)).Where(f => !f.field.IsGhost).ToList();
      var covered = new List<List<ExtendedPattern?>>();
      foreach (var row in rows) {
        if (CoversAll(row[0])) {
          covered.Add([.. fields.Select(_ => (ExtendedPattern?)null), .. row[1..]]);
        } else if (row[0] is IdPattern pattern && pattern.Ctor == ctor) {
          covered.Add([.. fields.Select(f => (ExtendedPattern?)pattern.Arguments![f.index]), .. row[1..]]);
        }
      }

      if (covered.Count == 0) {
        return $"constructor '{ctor.Name}'";
      }

      if (Missing([.. fields.Select(f => f.field.Type.Subst(typeArguments)), .. rest], covered) is { } missing) {
        return missing;
      }
    }

    return null;
  }

  /// <summary>Whether a pattern matches every value of its type, and Dart sees that without the other cases.</summary>
  public static bool CoversAllAlone(ExtendedPattern pattern) =>
    CoversAll(pattern) || pattern is IdPattern { Ctor: { } ctor, Arguments: { } arguments }
      && Datatypes.IsRecord(ctor.EnclosingDatatype!)
      && ctor.Formals.Zip(arguments).All(pair => pair.First.IsGhost || CoversAllAlone(pair.Second));

  private static bool CoversAll(ExtendedPattern? pattern) =>
    pattern is null or IdPattern { Arguments: null, ResolvedLit: null, Ctor: null };

  // Two spellings of one character are one literal.
  private static object? Literal(ExtendedPattern? pattern) => (pattern as LitPattern)?.OptimisticallyDesugaredLit switch {
    CharLiteralExpr character => Emit.CharLiteral.Value(character),
    var literal => literal?.Value,
  };

  // Dafny allows alternatives only at the top of a pattern.
  private static IEnumerable<ExtendedPattern> Alternatives(ExtendedPattern pattern) =>
    pattern is DisjunctivePattern either ? either.Alternatives.SelectMany(Alternatives) : [pattern];
}
