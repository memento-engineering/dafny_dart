namespace DafnyDart.Check;

/// <summary>
/// The attributes a source file may contain. The list holds the ones that only steer the verifier: how
/// it splits its work, how long it may take, what it instantiates. None of them can make a false
/// statement pass, and none changes what compiled code means. Every other attribute is refused.
/// </summary>
public static class AttributeRules {
  private static readonly HashSet<string> Harmless = [
    "autoRevealDependencies", "contradiction", "disableNonlinearArithmetic", "error", "focus", "fuel", "induction",
    "inductionTrigger", "isolate_assertions", "opaque", "priority", "resource_limit", "rlimit", "split_here",
    "subsumption", "tailrecursion", "timeLimit", "timeLimitMultiplier", "transparent", "trigger", "vcs_max_cost",
    "vcs_max_keep_going_splits", "vcs_max_splits",
  ];

  private const string Unproved = "it leaves something unproved, and the Dart would rest on it";

  /// <summary>Why an attribute is refused, or null for one that only steers the verifier.</summary>
  public static string? Problem(string name) => name switch {
    _ when Harmless.Contains(name) => null,
    "extern" => "it would need hand-written Dart behind the generated code",
    "compile" => "it changes which declarations are compiled; make the declaration ghost instead",
    "nativeType" => "the Dart type of a newtype follows from its range",
    "autoReq" => "it adds preconditions that the source does not show; write the requires clause",
    "axiom" or "only" or "selective_checking" or "start_checking_here" or "verify" => Unproved,
    _ => "it is not on the translator's list of attributes that only steer the verifier",
  };
}
