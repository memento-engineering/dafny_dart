using System.Text;
using System.Text.RegularExpressions;
using DafnyDart.Model;

namespace DafnyDart.Emit;

/// <summary>Carries Dafny doc comments over as <c>///</c> lines.</summary>
public sealed class DocComments {
  private static readonly Regex Reference = new(@"\[([A-Za-z][\w'?]*)\]");
  private static readonly Regex Docstring = new(@"/\*\*(?:[^*]|\*(?!/))*\*/");

  private readonly DafnyOptions options;
  private readonly IReadOnlyDictionary<string, string> references;

  /// <summary>Creates the doc comment writer for one library.</summary>
  public DocComments(DafnyOptions options, NameTable names) {
    this.options = options;
    references = names.DocReferences();
  }

  /// <summary>The doc comment of a declaration, ending in a line break, or nothing.</summary>
  public string Of(IHasDocstring declaration) {
    var text = declaration.GetDocstring(options);
    if (string.IsNullOrWhiteSpace(text)) {
      return "";
    }

    text = Reference.Replace(text, match => references.TryGetValue(match.Groups[1].Value, out var dart) ? $"[{dart}]" : match.Value);
    var lines = new StringBuilder();
    foreach (var line in text.Split('\n')) {
      lines.Append($"/// {line.TrimEnd()}".TrimEnd()).Append('\n');
    }

    return lines.ToString();
  }

  /// <summary>
  /// The doc comment of a datatype field. Dafny has none for fields, so this reads the comment in
  /// front of the field's name, as Dafny does for declarations.
  /// </summary>
  public string Of(Formal field) => Of(new FieldDocstring(field.StartToken));

  private sealed class FieldDocstring(Token start) : IHasDocstring {
    public string? GetTriviaContainingDocstring() =>
      Last(start.LeadingTrivia) ?? (start.Prev is { val: "(" or "," } before ? Last(before.TrailingTrivia) : null);

    private static string? Last(string? trivia) => Docstring.Matches(trivia ?? "").LastOrDefault()?.Value;
  }
}
