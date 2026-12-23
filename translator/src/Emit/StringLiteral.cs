using System.Text;

namespace DafnyDart.Emit;

/// <summary>Writes integers as Dart int literals.</summary>
public static class IntLiteral {
  /// <summary>The decimal literal, with separators between groups of three once it has five digits.</summary>
  public static string Of(BigInteger value) {
    var digits = BigInteger.Abs(value).ToString();
    var sign = value.Sign < 0 ? "-" : "";
    if (digits.Length < 5) {
      return sign + digits;
    }

    var first = (digits.Length - 1) % 3 + 1;
    return sign + digits[..first] + string.Concat(digits[first..].Chunk(3).Select(group => "_" + new string(group)));
  }
}

/// <summary>Writes the value of a Dafny string literal as a single-quoted, plain ASCII Dart literal.</summary>
public static class StringLiteral {
  /// <summary>The Dart literal with the same Unicode scalar values.</summary>
  public static string Of(StringLiteralExpr literal) {
    var dart = new StringBuilder("'");
    foreach (var c in Scalars(Util.UnescapedCharacters(unicodeChars: true, (string)literal.Value!, literal.IsVerbatim))) {
      dart.Append(c switch {
        '\\' => @"\\",
        '\'' => @"\'",
        '$' => @"\$",
        '\n' => @"\n",
        '\r' => @"\r",
        '\t' => @"\t",
        >= 0x20 and < 0x7F => ((char)c).ToString(),
        _ => $"\\u{{{c:X}}}",
      });
    }

    return dart.Append('\'').ToString();
  }

  // Dafny hands out a character beyond U+FFFF that was typed and not escaped as two surrogates.
  private static IEnumerable<int> Scalars(IEnumerable<int> characters) {
    int? high = null;
    foreach (var c in characters) {
      if (high is { } first) {
        high = null;
        if (c is >= 0xDC00 and <= 0xDFFF) {
          yield return 0x10000 + ((first - 0xD800) << 10) + (c - 0xDC00);
          continue;
        }

        yield return first;
      }

      if (c is >= 0xD800 and <= 0xDBFF) {
        high = c;
      } else {
        yield return c;
      }
    }

    if (high is { } last) {
      yield return last;
    }
  }
}
