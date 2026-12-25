namespace DafnyDart.Emit;

/// <summary>How tightly a Dart expression binds, from loosest to tightest.</summary>
public enum Binding {
  /// <summary><c>(A x) =&gt; e</c>, or with a block for a body.</summary>
  FunctionLiteral,
  /// <summary><c>c ? a : b</c></summary>
  Conditional,
  /// <summary><c>||</c></summary>
  Or,
  /// <summary><c>&amp;&amp;</c></summary>
  And,
  /// <summary><c>==</c> and <c>!=</c></summary>
  Equality,
  /// <summary><c>&lt;</c>, <c>&lt;=</c>, <c>&gt;</c>, <c>&gt;=</c>, <c>is</c> and <c>is!</c></summary>
  Relational,
  /// <summary><c>+</c> and <c>-</c></summary>
  Additive,
  /// <summary><c>*</c>, <c>/</c> and <c>%</c></summary>
  Multiplicative,
  /// <summary>Prefix <c>-</c> and <c>!</c>, and a negative literal.</summary>
  Prefix,
  /// <summary>A name, literal, call, index, member access, constructor call or switch expression.</summary>
  Primary,
}

/// <summary>
/// A piece of Dart with its precedence. Parentheses come from here and only from here: they follow
/// from the tree, never from what the author typed.
/// </summary>
public readonly record struct DartExpr(string Text, Binding Binds) {
  // Whether the text has a `<` outside all brackets, or a `>` in front of a parenthesis. See List.
  private bool OpensTypeArguments { get; init; }
  private bool ClosesTypeArguments { get; init; }

  /// <summary>An expression of the tightest group.</summary>
  public static DartExpr Primary(string text) => new(text, Binding.Primary);

  /// <summary>
  /// A binary operator, all of which associate to the left. The right operand is parenthesized when
  /// it binds as tight as the operator, so the Dart keeps the shape of the Dafny tree. Comparisons
  /// and equalities do not chain, so both of their operands must bind tighter; an equality also puts
  /// parentheses around a comparison, for the reader.
  /// </summary>
  public static DartExpr Binary(DartExpr left, string op, DartExpr right, Binding binds) {
    var (least, strict) = binds switch {
      Binding.Equality => (Binding.Additive, Binding.Additive),
      Binding.Relational => (Binding.Additive, Binding.Additive),
      _ => (binds, binds + 1),
    };
    var after = right.AtLeast(strict);
    var (l, r) = (left.Binds >= least ? left : default, right.Binds >= strict ? right : default);
    return new DartExpr($"{left.AtLeast(least)} {op} {after}", binds) {
      OpensTypeArguments = op == "<" || l.OpensTypeArguments || r.OpensTypeArguments,
      ClosesTypeArguments = (op == ">" && after.StartsWith('(')) || l.ClosesTypeArguments || r.ClosesTypeArguments,
    };
  }

  /// <summary>
  /// Arguments, elements or components with commas between them. Dart reads <c>f(a &lt; b, c &gt; (d))</c>
  /// as a call of a generic <c>a</c>, so an item with a <c>&lt;</c> gets parentheses when a later one
  /// has a <c>&gt;</c> in front of a parenthesis.
  /// </summary>
  public static string List(IEnumerable<DartExpr> items) => string.Join(", ", Items(items));

  /// <summary>Arguments under the same rule as <see cref="List"/>, each with its name when it has one.</summary>
  public static string Arguments(IEnumerable<(string? Name, DartExpr Value)> arguments) {
    var all = arguments.ToList();
    return string.Join(", ", Items(all.Select(a => a.Value)).Zip(all, (text, a) => a.Name == null ? text : $"{a.Name}: {text}"));
  }

  /// <summary>The entries of a map literal, under the same rule as <see cref="List"/>.</summary>
  public static string Entries(IEnumerable<(DartExpr Key, DartExpr Value)> entries) =>
    string.Join(", ", Items(entries.SelectMany(e => new[] { e.Key, e.Value })).Chunk(2).Select(e => $"{e[0]}: {e[1]}"));

  private static IEnumerable<string> Items(IEnumerable<DartExpr> items) {
    var all = items.ToList();
    var last = all.FindLastIndex(item => item.ClosesTypeArguments);
    return all.Select((item, i) => item.OpensTypeArguments && i < last ? $"({item.Text})" : item.Text);
  }

  /// <summary>A prefix operator.</summary>
  public static DartExpr Unary(string op, DartExpr operand) => new($"{op}{operand.Tight}", Binding.Prefix);

  /// <summary>
  /// A function literal with one expression as its body. The body is not in brackets, so its marks for
  /// <see cref="List"/> are those of the literal.
  /// </summary>
  public static DartExpr Arrow(string parameters, DartExpr body) => body with {
    Text = $"{parameters} => {body.Text}",
    Binds = Binding.FunctionLiteral,
  };

  /// <summary>
  /// The conditional expression. A function literal in either branch gets parentheses, because a reader
  /// could take what follows its arrow for a part of the conditional.
  /// </summary>
  public static DartExpr Conditional(DartExpr test, DartExpr then, DartExpr otherwise) =>
    new($"{test.AtLeast(Binding.Or)} ? {then.AtLeast(Binding.Or)} : {otherwise.AtLeast(Binding.Conditional)}", Binding.Conditional) {
      // A parenthesized operand counts too; that costs a pair of parentheses at worst.
      OpensTypeArguments = test.OpensTypeArguments || then.OpensTypeArguments || otherwise.OpensTypeArguments,
      ClosesTypeArguments = test.ClosesTypeArguments || then.ClosesTypeArguments || otherwise.ClosesTypeArguments,
    };

  /// <summary>A member access or method call on this expression.</summary>
  public DartExpr Dot(string member) => Primary($"{Tight}.{member}");

  /// <summary>The text for a place that takes only the tightest group, such as a receiver.</summary>
  public string Tight => AtLeast(Binding.Primary);

  private string AtLeast(Binding least) => Binds >= least ? Text : $"({Text})";
}
