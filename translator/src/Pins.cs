namespace DafnyDart;

/// <summary>The versions this translator is tied to. Both appear in every generated file.</summary>
public static class Pins {
  /// <summary>The version of the translator, as written in the generated header.</summary>
  public const string Translator = "0.1.0";

  /// <summary>The only version of Dafny the translator runs under.</summary>
  public const string Dafny = "4.11.0";

  /// <summary>
  /// Says why the running Dafny is not the pinned one, or returns null when it is. The resolved
  /// program is not a stable interface, so another version could silently change its meaning.
  /// </summary>
  public static string? Mismatch(DafnyOptions options) {
    var running = string.Join('.', options.VersionNumber.Split('+', '-')[0].Split('.').Take(3));
    return running == Dafny
      ? null
      : $"dafny_dart {Translator} runs only under Dafny {Dafny}, and this is Dafny {options.VersionNumber}; "
        + "install the pinned version with tool/bootstrap.sh";
  }
}
