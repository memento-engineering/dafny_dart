namespace DafnyDart.Emit;

/// <summary>
/// The Dart names of the parameters, variables and type parameters in scope at the place that is being
/// written, by Dart's rules: a variable is in scope in its whole block, also in front of its
/// declaration. A member of <c>this</c> with such a name needs <c>this.</c> in front of it.
/// </summary>
public sealed class LocalScope {
  private readonly List<string> names = [];

  /// <summary>Whether a parameter, variable or type parameter in scope has this Dart name.</summary>
  public bool Contains(string name) => names.Contains(name);

  /// <summary>Runs <paramref name="write"/> with <paramref name="added"/> in scope as well, and returns what it wrote.</summary>
  public T With<T>(IEnumerable<string> added, System.Func<T> write) {
    var mark = names.Count;
    names.AddRange(added);
    var written = write();
    names.RemoveRange(mark, names.Count - mark);
    return written;
  }
}
