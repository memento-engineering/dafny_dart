using System.Globalization;
using System.Text;
using System.Text.RegularExpressions;

namespace DafnyDart.Emit;

/// <summary>
/// Writes the text of a Dafny doc comment so that Dart's Markdown shows it as the author typed it.
/// Outside code, <c>map&lt;string, int&gt;</c> would be an HTML tag; and a character that cannot be
/// seen would hide in a diff.
/// </summary>
public static class DocMarkdown {
  // What is skipped comes first: an escaped character, a code span, a reference, the target of a link, an address
  // in angle brackets. What is left of `<` is escaped where Markdown could read a tag.
  private static readonly Regex Token = new("""
    \\.
    | (?<!`)(?<ticks>`+)(?!`).*?(?<!`)\k<ticks>(?!`)
    | \[[^\]]*\](?!\()
    | (?<=\])\(<[^<>]*>
    | <[A-Za-z][A-Za-z0-9+.\-]+:[^\s<>]*>
    | <[^\s<>@]+@[^\s<>@]+>
    | (?<tag><(?=[A-Za-z/!?]))
    """, RegexOptions.IgnorePatternWhitespace);

  private static readonly Regex Fence = new(@"^ {0,3}(?<fence>`{3,}(?=[^`]*$)|~{3,})(?<info>.*)$");

  /// <summary>The lines of a doc comment, without the slashes and without trailing space.</summary>
  public static IEnumerable<string> Lines(string text) {
    string? fence = null;
    var codeMayStart = true; // an indented block of code needs an empty line or more code before it
    foreach (var raw in text.Split('\n')) {
      var line = Visible(raw.TrimEnd());
      var match = Fence.Match(line);
      var marks = match.Groups["fence"].Value;
      if (fence != null) {
        if (marks.StartsWith(fence, System.StringComparison.Ordinal) && match.Groups["info"].Value == "") {
          fence = null;
        }

        yield return line;
      } else if (match.Success) {
        fence = marks;
        yield return line;
      } else if (codeMayStart && (line.StartsWith("    ") || line.StartsWith('\t'))) {
        yield return line;
        continue;
      } else {
        yield return Token.Replace(line, token => token.Groups["tag"].Success ? @"\<" : token.Value);
      }

      codeMayStart = line == "";
    }
  }

  // Control and format characters and the two Unicode line ends, written as in a string literal.
  private static string Visible(string line) {
    var visible = new StringBuilder();
    foreach (var rune in line.EnumerateRunes()) {
      var isHidden = rune.Value != '\t' && Rune.GetUnicodeCategory(rune) is UnicodeCategory.Control
        or UnicodeCategory.Format or UnicodeCategory.LineSeparator or UnicodeCategory.ParagraphSeparator;
      visible.Append(isHidden ? $"\\u{{{rune.Value:X}}}" : rune.ToString());
    }

    return visible.ToString();
  }
}
