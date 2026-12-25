namespace DafnyDart.Model;

/// <summary>One module of the program and the declarations in it that are not ghost.</summary>
/// <param name="Definition">Dafny's module.</param>
/// <param name="Declarations">
/// Types and functions in source order. A function outside any type sits next to the types, as the
/// author wrote it, although Dafny keeps it in a default class.
/// </param>
public sealed record CompiledModule(ModuleDefinition Definition, IReadOnlyList<Declaration> Declarations);

/// <summary>What Dafny compiles, in the order in which Dart gets it.</summary>
public sealed class CompiledProgram {
  private readonly HashSet<Declaration> all;
  private readonly HashSet<Declaration> isPrivate = [];
  private readonly HashSet<Declaration> isProvidedOnly = [];

  /// <summary>
  /// Collects the compiled modules and declarations of a resolved program, which is translated with
  /// its strings as <paramref name="codePoints"/> says.
  /// </summary>
  public CompiledProgram(Program program, bool codePoints) {
    Program = program;
    CodePoints = codePoints;
    Modules = program.Modules()
      .Where(module => module.ShouldCompile(program.Compilation) || Attributes.Contains(module.Attributes, "compile"))
      .Select(module => new CompiledModule(module, CompiledDeclarations(module)))
      .ToList();
    all = Modules.SelectMany(module => module.Declarations.Concat(MembersOf(module))).ToHashSet();
    foreach (var module in Modules) {
      if (DefaultExports(module.Definition) is { } exported) {
        // The set names each function of a datatype by itself, whatever it says of the datatype.
        isPrivate.UnionWith(module.Declarations.Concat(MembersOf(module)).Where(d => !exported.ContainsKey(d)));
        isProvidedOnly.UnionWith(module.Declarations.Where(d => exported.TryGetValue(d, out var isRevealed) && !isRevealed));
      }
    }
  }

  /// <summary>Dafny's resolved program.</summary>
  public Program Program { get; }

  /// <summary>
  /// Whether every string of the library is a <c>ValueString</c>, the string of Unicode scalar values
  /// of the runtime package. Otherwise every one is a Dart <c>String</c>.
  /// </summary>
  public bool CodePoints { get; }

  /// <summary>Whether Dafny was asked for the proof. Without one, only a test may use the Dart.</summary>
  public bool IsVerified =>
    !Program.Options.Get(BoogieOptionBag.NoVerify) && !Program.Options.Get(BoogieOptionBag.HiddenNoVerify);

  /// <summary>The compiled modules, each after the modules it imports.</summary>
  public IReadOnlyList<CompiledModule> Modules { get; }

  /// <summary>
  /// Every compiled declaration, in the order in which Dart gets it. A function declared in a datatype
  /// is a part of the datatype and not listed.
  /// </summary>
  public IEnumerable<Declaration> Declarations => Modules.SelectMany(module => module.Declarations);

  /// <summary>
  /// Whether the declaration, or the function declared in a datatype, is part of the translated program
  /// and not of a library.
  /// </summary>
  public bool Contains(Declaration declaration) => all.Contains(declaration);

  /// <summary>Whether hand-written Dart can reach the declaration.</summary>
  public bool IsPublic(Declaration declaration) => !isPrivate.Contains(declaration);

  /// <summary>
  /// Whether hand-written Dart gets the name of a datatype and nothing inside it: the default export
  /// set provides the datatype, and neither that set nor one it extends reveals it.
  /// </summary>
  public bool IsProvidedOnly(DatatypeDecl datatype) => isProvidedOnly.Contains(datatype);

  /// <summary>The Dart shape of a datatype, which depends on what hand-written Dart may see of it.</summary>
  public DatatypeShape ShapeOf(DatatypeDecl datatype) => Datatypes.ShapeOf(datatype, IsProvidedOnly(datatype));

  // The functions declared in the datatypes of a module, which are no declarations of the library.
  private static IEnumerable<Declaration> MembersOf(CompiledModule module) =>
    module.Declarations.OfType<DatatypeDecl>().SelectMany(Datatypes.Functions);

  private static List<Declaration> CompiledDeclarations(ModuleDefinition module) {
    var declarations = new List<Declaration>();
    foreach (var decl in module.TopLevelDecls) {
      switch (decl) {
        case ModuleDecl:
          break; // imports, export sets and submodules; a submodule is a module of its own
        case DefaultClassDecl defaultClass:
          declarations.AddRange(defaultClass.Members.Where(member => !member.IsGhost));
          break;
        default:
          declarations.Add(decl);
          break;
      }
    }

    // Dafny lists the default class first. Files keep the order in which Dafny lists them.
    var files = declarations.Select(d => d.Origin.Uri).Distinct().ToList();
    return declarations
      .OrderBy(d => files.IndexOf(d.Origin.Uri))
      .ThenBy(d => d.StartToken.line)
      .ThenBy(d => d.StartToken.col)
      .ToList();
  }

  // What the default export set and the sets it extends export, and whether any of them reveals it.
  // Null when the module has no export set, which exports everything.
  private static Dictionary<Declaration, bool>? DefaultExports(ModuleDefinition module) {
    var sets = module.TopLevelDecls.OfType<ModuleExportDecl>().ToList();
    if (sets.Count == 0) {
      return null;
    }

    var exported = new Dictionary<Declaration, bool>();
    var visited = new HashSet<ModuleExportDecl>();
    void Take(ModuleExportDecl set) {
      if (visited.Add(set)) {
        foreach (var export in set.Exports) {
          exported[export.Decl] = !export.Opaque || exported.GetValueOrDefault(export.Decl);
        }

        set.ExtendDecls.ForEach(Take);
      }
    }

    sets.Where(set => set.IsDefault).ToList().ForEach(Take);
    return exported;
  }
}
