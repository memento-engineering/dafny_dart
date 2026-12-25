using DafnyDart.Check;
using DafnyDart.Emit;
using DafnyDart.Model;
using Microsoft.Dafny.Compilers;
using Microsoft.Dafny.Plugins;

namespace DafnyDart;

/// <summary>Registers the Dart backend with Dafny (`dafny build -t:dart --plugin DafnyDart.dll`).</summary>
public class DartPluginConfiguration : PluginConfiguration {
  private IReadOnlyList<string> arguments = [];

  /// <summary>
  /// Keeps the arguments of the plugin, which stand after the comma of <c>--plugin</c>. The backend
  /// checks them: Dafny would hide an exception thrown here behind an error of its own.
  /// </summary>
  public override void ParseArguments(string[] args) => arguments = args;

  /// <inheritdoc/>
  public override IExecutableBackend[] GetCompilers(DafnyOptions options) => [new DartBackend(options, arguments)];
}

/// <summary>
/// Walks Dafny's resolved program and emits one Dart library.
///
/// The work has three steps: <see cref="CompiledProgram"/> collects what is compiled,
/// <see cref="SubsetChecker"/> refuses everything outside docs/subset.md, and
/// <see cref="LibraryEmitter"/> writes the Dart. Nothing is written unless the second step is clean.
/// </summary>
public class DartBackend : DafnyExecutableBackend {
  // Asks for a library whose strings are ValueStrings. tool/translate.sh offers it as --code-points.
  private const string CodePoints = "code-points";

  private readonly IReadOnlyList<string> arguments;

  /// <summary>Creates the backend for one run of Dafny with the arguments of the plugin.</summary>
  public DartBackend(DafnyOptions options, IReadOnlyList<string> arguments) : base(options) =>
    this.arguments = arguments;

  /// <inheritdoc/>
  public override IReadOnlySet<string> SupportedExtensions => new HashSet<string> { ".dart" };
  /// <inheritdoc/>
  public override string TargetName => "Dart";
  /// <inheritdoc/>
  public override string TargetId => "dart";
  /// <inheritdoc/>
  public override bool IsStable => false;
  /// <inheritdoc/>
  public override string TargetExtension => "dart";
  /// <inheritdoc/>
  public override bool SupportsInMemoryCompilation => false;
  /// <inheritdoc/>
  public override bool TextualTargetIsExecutable => false;
  /// <inheritdoc/>
  public override IReadOnlySet<string> SupportedNativeTypes => new HashSet<string> { "number" };

  /// <inheritdoc/>
  public override void Compile(Program program, string dafnyProgramName, ConcreteSyntaxTree output) {
    if (Pins.Mismatch(program.Options) is { } mismatch) {
      program.Reporter.Error(MessageSource.Compiler, Token.Cli, mismatch);
      return;
    }

    var unknown = arguments.Where(argument => argument != CodePoints).ToList();
    foreach (var argument in unknown) {
      program.Reporter.Error(MessageSource.Compiler, program.GetStartOfFirstFileToken() ?? Token.Cli,
        $"Dart backend: unknown plugin argument '{argument}'");
    }

    if (unknown.Count > 0) {
      return;
    }

    var refusals = new Refusals();
    var dart = "";
    try {
      var compiled = new CompiledProgram(program, arguments.Contains(CodePoints));
      var names = new SubsetChecker(compiled, refusals).Check();
      if (!refusals.Any) {
        dart = new LibraryEmitter(compiled, names).Emit();
      }
    } catch (RefusalException refusal) {
      // The checker let something through that the emitter has no case for. That is a bug in the
      // checker, and still a refusal for the user: no Dart is written.
      refusals.Add(refusal.Refusal);
    } catch (System.Exception bug) {
      program.Reporter.Error(MessageSource.Compiler, program.GetStartOfFirstFileToken() ?? Token.Cli,
        $"Dart backend: internal error, please report it with the Dafny source: {bug}");
      dart = "";
    }

    refusals.ReportTo(program.Reporter);
    if (!refusals.Any && dart != "") {
      output.Write(dart);
    }
  }

  /// <summary>Emits nothing: a Dart library has no entry point, and methods are refused.</summary>
  public override void EmitCallToMain(Method mainMethod, string baseName, ConcreteSyntaxTree output) { }

  // Dafny's base class asks for an intermediate-AST generator before compiling. This backend
  // overrides Compile and walks the resolved program, so the generator is never given a program.
  /// <inheritdoc/>
  protected override DafnyWrittenCodeGenerator CreateDafnyWrittenCompiler() => new UnusedGenerator();

  private sealed class UnusedGenerator : DafnyWrittenCodeGenerator {
    public override void Compile(Dafny.Sequence<DAST.Module> program,
      Dafny.Sequence<Dafny.ISequence<Dafny.Rune>> otherFiles, ConcreteSyntaxTree w) =>
      throw new System.NotSupportedException("The Dart backend does not use the intermediate AST.");

    public override Dafny.ISequence<Dafny.Rune> EmitCallToMain(DAST.Expression companion,
      Dafny.Sequence<Dafny.Rune> mainMethodName, bool hasArguments) =>
      Dafny.Sequence<Dafny.Rune>.UnicodeFromString("");
  }
}
