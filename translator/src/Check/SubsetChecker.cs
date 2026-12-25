using DafnyDart.Model;

namespace DafnyDart.Check;

/// <summary>
/// The allowlist over the resolved program. It accepts the declarations, types and expressions that
/// docs/subset.md lists and refuses every other node, including node kinds it has never heard of.
/// It runs before anything is emitted, and it reports every independent refusal.
/// </summary>
public sealed class SubsetChecker {
  private readonly CompiledProgram program;
  private readonly Refusals refusals;
  private readonly HashSet<Declaration> refused = [];

  /// <summary>Creates a checker that adds what it refuses to <paramref name="refusals"/>.</summary>
  public SubsetChecker(CompiledProgram program, Refusals refusals) {
    this.program = program;
    this.refusals = refusals;
  }

  /// <summary>Checks the whole program and returns the names of its declarations.</summary>
  public NameTable Check() {
    CheckBuild();
    new ProofChecker(program, refusals, refused).Check();
    foreach (var module in program.Modules.Where(module => Refuses(module.Definition))) {
      refused.UnionWith(module.Declarations);
    }

    // Shapes come first, for the whole program: a use of a refused declaration is not refused again,
    // so everything after this needs to know which declarations were.
    foreach (var declaration in program.Declarations.Where(d => !refused.Contains(d)).ToList()) {
      if (new DeclarationChecker(program, refusals).Refuses(declaration)) {
        refused.Add(declaration);
      }
    }

    // The datatype stays usable without a member that is refused. The build fails either way.
    foreach (var member in program.Declarations.OfType<DatatypeDecl>().Where(d => !refused.Contains(d))
      .SelectMany(Datatypes.DeclaredMembers).Where(member => !refused.Contains(member)).ToList()) {
      if (new DeclarationChecker(program, refusals).Refuses(member)) {
        refused.Add(member);
      }
    }

    var accepted = program.Declarations.Where(d => !refused.Contains(d)).ToList();
    var names = new NameChecker(program, refusals).Check(accepted, refused);
    var elements = new ElementParameters(program);
    foreach (var declaration in accepted) {
      var types = new TypeChecker(program, refusals, elements);
      switch (declaration) {
        case DatatypeDecl datatype:
          foreach (var ctor in datatype.Ctors) {
            CheckParameters(Datatypes.CompiledFields(ctor).ToList(), types, FunctionPlace.Field,
              _ => $"field of constructor '{ctor.Name}'", _ => $"field of constructor '{ctor.Name}'");
          }

          foreach (var function in Datatypes.Functions(datatype).Where(f => !refused.Contains(f))) {
            CheckFunction(function, names, new TypeChecker(program, refusals, elements));
          }

          break;
        case TypeSynonymDecl synonym:
          types.Check(synonym.Rhs, synonym.NameNode.Origin, FunctionPlace.Open);
          break;
        case Function function:
          CheckFunction(function, names, types);
          break;
      }
    }

    return names;
  }

  private void CheckBuild() {
    var sources = program.Program.Compilation.RootSourceUris;
    if (sources.Count != 1) {
      refusals.Add(program.Program.GetStartOfFirstFileToken() ?? Token.Cli, "build",
        "one Dart library comes from one Dafny file; give one file and let it include the others");
    }

    if (!program.Program.Options.Get(CommonOptionBag.UnicodeCharacters)) {
      refusals.Add(program.Program.GetStartOfFirstFileToken() ?? Token.Cli, "build",
        "strings are translated for Dafny's default --unicode-char:true");
    }

    // Dafny only warns about a loop or a forall statement without a body, which it takes on trust.
    if (program.Program.Options.Get(CommonOptionBag.AllowWarnings)) {
      refusals.Add(program.Program.GetStartOfFirstFileToken() ?? Token.Cli, "build",
        "some of Dafny's warnings mean that a part of the proof is missing; "
        + "remove --allow-warnings, or allow-warnings in the project file, and fix what Dafny warns about");
    }
  }

  private bool Refuses(ModuleDefinition module) {
    var problem =
      module.ModuleKind != ModuleKindEnum.Concrete ? "it is abstract or replaceable, and only concrete modules have Dart"
      : module.Implements != null ? "it refines another module, which is deferred"
      : module.EnclosingModule is { IsDefaultModule: false } ? "it is nested in another module, which is deferred"
      : null;
    if (problem != null) {
      refusals.Add(module.NameNode.Origin, $"module '{module.Name}'", problem);
    }

    return problem != null;
  }

  private void CheckFunction(Function function, NameTable names, TypeChecker types) {
    var isPublic = program.IsPublic(function);
    CheckParameters(function.Ins.Where(p => !p.IsGhost).ToList(), types,
      isPublic ? FunctionPlace.PublicParameter : FunctionPlace.Open,
      p => $"parameter '{p.Name}' of function '{function.Name}'",
      p => $"default value of parameter '{p.Name}' of function '{function.Name}'");
    types.Check(function.ResultType, function.NameNode.Origin,
      isPublic ? FunctionPlace.PublicResult : FunctionPlace.Open);
    types.EndSignature();
    if (isPublic) {
      CheckTotal(function);
    }

    new ExpressionChecker(program, refusals, refused, names, types, function).CheckBody();
  }

  // Dart takes optional positional parameters or named ones, last in both cases, and constants as
  // default values. The parameters are the compiled ones of a function or a constructor.
  private void CheckParameters(List<Formal> parameters, TypeChecker types, FunctionPlace place,
    System.Func<Formal, string> phrase, System.Func<Formal, string> defaultPhrase) {
    var hasNamed = parameters.Any(p => p.IsNameOnly);
    var afterDefault = false;
    foreach (var parameter in parameters) {
      var isSupported = types.Check(parameter.Type, parameter.Origin, place);
      if (!parameter.IsNameOnly && parameter.DefaultValue != null && hasNamed) {
        refusals.Add(parameter.Origin, phrase(parameter),
          $"'{parameter.Name}' has a default value by position next to a nameonly one, and Dart allows only one of the two; make it nameonly too");
      } else if (!parameter.IsNameOnly && parameter.DefaultValue == null && afterDefault) {
        refusals.Add(parameter.Origin, phrase(parameter),
          $"'{parameter.Name}' has no default value and follows one that has, and Dart leaves out only the last ones; reorder them or use nameonly");
      }

      if (isSupported && parameter.DefaultValue is { } value && !Constants.IsConstant(value, program.CodePoints)) {
        refusals.Add(value.Origin, defaultPhrase(parameter), NoConstant(value));
      }

      afterDefault |= !parameter.IsNameOnly && parameter.DefaultValue != null;
    }
  }

  private string NoConstant(Expression value) =>
    program.CodePoints && (TypeFacts.IsString(value.Type) || Constants.IsConstant(value, codePoints: false))
      ? "with --code-points a string is a ValueString, which is no Dart constant; leave the default out"
      : $"it is not a Dart constant: a bool, {(program.CodePoints ? "" : "a string, ")}a bounded newtype's literal, "
        + "an empty collection, or a constructor call of such values, none with a type parameter in its type";

  private void CheckTotal(Function function) {
    if (function.Req.Count > 0) {
      refusals.Add(function.Req[0].E.Origin, $"requires clause on public function '{function.Name}'",
        "a function that Dart can call must be total, because Dart callers are not verified; "
        + "remove the precondition or leave the function out of the module's default export set");
    }

    foreach (var parameter in function.Ins.Where(p => !p.IsGhost && TypeFacts.ContainsNat(p.Type))) {
      refusals.Add(parameter.Origin, $"parameter '{parameter.Name}' of public function '{function.Name}'",
        "its type contains nat, and a Dart caller could pass a negative BigInt; "
        + "use int or a bounded newtype, or leave the function out of the module's default export set");
    }

    foreach (var parameter in function.Ins.Where(p => program.CodePoints && !p.IsGhost && TypeFacts.ContainsChar(p.Type))) {
      refusals.Add(parameter.Origin, $"parameter '{parameter.Name}' of public function '{function.Name}'",
        "its type contains char, and a Dart caller could pass an int that is no Unicode scalar value; take a string, "
        + "or make the function private by leaving it out of the module's default export set");
    }

    // A Dart caller hands over the receiver like an argument.
    if (Members.DatatypeOf(function) is not { } datatype || Members.IsStatic(function)) {
      return;
    }

    var receiver = $"receiver of public function '{function.Name}' of datatype '{datatype.Name}'";
    if (TypeFacts.ContainsNat(datatype)) {
      refusals.Add(function.NameNode.Origin, receiver,
        "the datatype contains nat, and a Dart caller could hand over a value with a negative BigInt; "
        + "use int or a bounded newtype in the field, or leave the function out of the module's default export set");
    }

    if (program.CodePoints && TypeFacts.ContainsChar(datatype)) {
      refusals.Add(function.NameNode.Origin, receiver,
        "the datatype contains char, and a Dart caller could hand over a value with an int that is no Unicode scalar value; "
        + "use string in the field, or make the function private by leaving it out of the module's default export set");
    }
  }
}
