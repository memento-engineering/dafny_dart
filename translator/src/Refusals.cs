namespace DafnyDart;

/// <summary>One construct the translator does not compile, in the shape docs/subset.md fixes.</summary>
/// <param name="Origin">Where Dafny reports it.</param>
/// <param name="Construct">The phrase for the construct, such as <c>class 'Counter'</c>.</param>
/// <param name="Reason">One sentence without a final full stop.</param>
public sealed record Refusal(IOrigin Origin, string Construct, string Reason) {
  /// <summary>The message as Dafny prints it after the position.</summary>
  public string Message => $"Dart backend: unsupported {Construct}: {Reason}";
}

/// <summary>Thrown by the emitter for a node it has no case for.</summary>
public sealed class RefusalException : System.Exception {
  /// <summary>Creates the exception for one refusal.</summary>
  public RefusalException(IOrigin origin, string construct, string reason)
    : base($"unsupported {construct}: {reason}") {
    Refusal = new Refusal(origin, construct, reason);
  }

  /// <summary>What was refused.</summary>
  public Refusal Refusal { get; }
}

/// <summary>Collects refusals and reports them through Dafny, in source order.</summary>
public sealed class Refusals {
  private readonly List<Refusal> refusals = [];

  /// <summary>Whether anything was refused.</summary>
  public bool Any => refusals.Count > 0;

  /// <summary>Records a refusal.</summary>
  public void Add(Refusal refusal) => refusals.Add(refusal);

  /// <summary>Records a refusal.</summary>
  public void Add(IOrigin origin, string construct, string reason) => Add(new Refusal(origin, construct, reason));

  /// <summary>Hands every refusal to Dafny's error reporter, sorted by position and without repeats.</summary>
  public void ReportTo(ErrorReporter reporter) {
    var sorted = refusals
      .OrderBy(r => r.Origin.Uri?.ToString() ?? "", System.StringComparer.Ordinal)
      .ThenBy(r => r.Origin.line)
      .ThenBy(r => r.Origin.col)
      .Select(r => (r.Origin, r.Message, Key: (r.Origin.Uri, r.Origin.line, r.Origin.col, r.Message)))
      .DistinctBy(r => r.Key);
    foreach (var (origin, message, _) in sorted) {
      reporter.Error(MessageSource.Compiler, origin, message);
    }
  }
}
