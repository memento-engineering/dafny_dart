using DafnyDart.Model;

namespace DafnyDart.Check;

/// <summary>
/// Refuses a program whose proof has a hole: a file that this run did not verify, an <c>assume</c>, an
/// attribute that <see cref="AttributeRules"/> does not accept where it stands, and a ghost declaration
/// without a body.
///
/// This is the one check that looks at ghost code. It reads the tokens of the source files and not
/// the resolved program, so an attribute or an assumption cannot hide in a place that a walk over the
/// syntax tree forgets.
/// </summary>
public sealed class ProofChecker {
  // The words that may stand in front of the `@` of a label, as in `old@Before(x)`.
  private static readonly HashSet<string> Labelled = ["old", "allocated", "fresh", "unchanged"];

  private readonly CompiledProgram compiled;
  private readonly Program program;
  private readonly Refusals refusals;
  private readonly HashSet<Declaration> refused;
  private readonly List<Owner> owners = [];
  private readonly List<IndDatatypeDecl> nullable;

  // A named stretch of source, and the declarations that are refused along with it.
  private sealed record Owner(string Name, Token Start, Token End, IReadOnlyList<Declaration> Declarations) {
    public int Length => End.pos - Start.pos;

    public bool Covers(Token token) => Start.Uri == token.Uri && Start.pos <= token.pos && token.pos <= End.pos;
  }

  /// <summary>
  /// Creates a checker that adds what it refuses to <paramref name="refusals"/>, and the declarations
  /// it finds at fault to <paramref name="refused"/>.
  /// </summary>
  public ProofChecker(CompiledProgram compiled, Refusals refusals, HashSet<Declaration> refused) {
    this.compiled = compiled;
    program = compiled.Program;
    this.refusals = refusals;
    this.refused = refused;
    nullable = program.Modules().SelectMany(module => module.TopLevelDecls).OfType<IndDatatypeDecl>()
      .Where(Datatypes.IsNullable).ToList();
    foreach (var module in program.Modules()) {
      var members = module.TopLevelDecls.OfType<TopLevelDeclWithMembers>()
        .SelectMany(type => type.Members).Where(member => member is not SpecialField).ToList();
      if (!module.IsDefaultModule) {
        owners.Add(new Owner(module.Name, module.StartToken, module.EndToken, [.. module.TopLevelDecls, .. members]));
      }

      foreach (var type in module.TopLevelDecls.Where(d => d is not (DefaultClassDecl or ModuleDecl))) {
        Add(type, type);
      }

      foreach (var ctor in module.TopLevelDecls.OfType<DatatypeDecl>().SelectMany(datatype => datatype.Ctors)) {
        Add(ctor, ctor.EnclosingDatatype!);
      }

      members.ForEach(member => Add(member, member));
    }
  }

  private void Add(Declaration declaration, Declaration atFault) =>
    owners.Add(new Owner(declaration.Name, declaration.StartToken, declaration.EndToken, [atFault]));

  /// <summary>Checks every source file of the program.</summary>
  public void Check() {
    CheckVerified();
    foreach (var first in owners.Select(owner => owner.Start).Where(token => token.Uri != null)
      .GroupBy(token => token.Uri).Select(FirstToken)) {
      for (var token = first; token != null; token = token.Next) {
        CheckToken(token);
      }
    }

    foreach (var member in program.Modules().SelectMany(module => module.TopLevelDecls)
      .OfType<TopLevelDeclWithMembers>().Where(type => type is DefaultClassDecl or DatatypeDecl or NewtypeDecl)
      .SelectMany(type => type.Members).Where(member => member.IsGhost && !refused.Contains(member))) {
      // Dafny makes a lemma without a body for each opaque function; it only says what the body is.
      if (!Attributes.Contains(member.Attributes, "opaque_reveal") && member is Function { Body: null } or Method { Body: null }) {
        refusals.Add(member.NameNode.Origin, $"{member.WhatKind} '{member.Name}'",
          "it has no body, so what it says is assumed and not proved");
      }
    }
  }

  private static Token FirstToken(IEnumerable<Token> tokens) {
    var token = tokens.MinBy(t => t.pos)!;
    while (token.Prev is { } before) {
      token = before;
    }

    return token;
  }

  // Dafny verifies only the file on the command line unless it is told otherwise, and says nothing.
  private void CheckVerified() {
    var unverified = program.Modules().SelectMany(module => module.TopLevelDecls)
      .SelectMany(d => d is DefaultClassDecl defaultClass ? defaultClass.Members : new List<Declaration> { d }.AsEnumerable())
      .Where(d => d.Origin.Uri != null && !d.ShouldVerify(program.Compilation))
      .Select(d => System.IO.Path.GetFileName(d.Origin.Uri.LocalPath))
      .Distinct();
    foreach (var file in unverified) {
      refusals.Add(program.GetStartOfFirstFileToken() ?? Token.Cli, "build",
        $"'{file}' is part of the program and this run did not verify it; pass --verify-included-files, as tool/translate.sh does");
    }
  }

  private void CheckToken(Token token) {
    if (token.val == "assume" && token.Prev?.val != "{:") {
      Refuse(token, "assume statement", "it leaves something unproved, and the Dart would rest on it");
    } else if (token.val == "{:" && token.Next is { } name && token.Prev?.val != "assume") {
      if (AttributeProblem(token, name) is { } problem) {
        Refuse(token, $"attribute {{:{name.val}}}", problem);
      }
    } else if (token.val == "@" && !Labelled.Contains(token.Prev?.val ?? "")) {
      Refuse(token, $"attribute @{token.Next?.val}", "only attributes written {:name} are supported");
    }
  }

  // Why the attribute that starts at the token is refused, or null when it is accepted.
  private string? AttributeProblem(Token start, Token name) =>
    name.val == Datatypes.NullableAttribute && nullable.FirstOrDefault(datatype => IsAttributeOf(datatype, start)) is { } marked
      ? AttributeRules.NullableProblem(marked, hasArgument: name.Next?.val != "}", compiled.IsProvidedOnly(marked))
      : AttributeRules.Problem(name.val);

  // The attributes of a datatype itself stand between its keyword and its name.
  private static bool IsAttributeOf(DatatypeDecl datatype, Token token) =>
    datatype.StartToken.Uri == token.Uri && datatype.StartToken.pos <= token.pos && token.pos < datatype.NameNode.StartToken.pos;

  private void Refuse(Token token, string construct, string reason) {
    var owner = owners.Where(o => o.Covers(token)).MinBy(o => o.Length);
    refusals.Add(token, owner == null ? construct : $"{construct} on '{owner.Name}'", reason);
    refused.UnionWith(owner?.Declarations ?? []);
  }
}
