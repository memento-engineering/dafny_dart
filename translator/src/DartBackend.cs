using System.Collections.Generic;
using Microsoft.Dafny;
using Microsoft.Dafny.Compilers;
using Microsoft.Dafny.Plugins;

namespace DafnyDart;

/// <summary>Registers the Dart backend with Dafny (`dafny build -t:dart --plugin DafnyDart.dll`).</summary>
public class DartPluginConfiguration : PluginConfiguration {
  public override IExecutableBackend[] GetCompilers(DafnyOptions options) =>
    new IExecutableBackend[] { new DartBackend(options) };
}

/// <summary>Walks Dafny's resolved program and emits Dart. Skeleton: lists what it sees.</summary>
public class DartBackend : DafnyExecutableBackend {
  public DartBackend(DafnyOptions options) : base(options) { }

  public override IReadOnlySet<string> SupportedExtensions => new HashSet<string> { ".dart" };
  public override string TargetName => "Dart";
  public override string TargetId => "dart";
  public override bool IsStable => false;
  public override string TargetExtension => "dart";
  public override bool SupportsInMemoryCompilation => false;
  public override bool TextualTargetIsExecutable => false;
  public override IReadOnlySet<string> SupportedNativeTypes => new HashSet<string> { "number" };

  public override void Compile(Program program, string dafnyProgramName, ConcreteSyntaxTree output) {
    foreach (var module in program.CompileModules) {
      foreach (var decl in module.TopLevelDecls) {
        output.WriteLine($"// {decl.GetType().Name} {module.Name}.{decl.Name}");
        if (decl is TopLevelDeclWithMembers withMembers) {
          foreach (var member in withMembers.Members) {
            if (member is Function { Body: not null } fn) {
              output.WriteLine($"//   function {fn.Name} ghost={fn.IsGhost} body={fn.Body.GetType().Name}");
            }
          }
        }
      }
    }
  }

  // Dafny's base class asks for an intermediate-AST generator before compiling. This backend
  // overrides Compile and walks the resolved program, so the generator is never given a program.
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
