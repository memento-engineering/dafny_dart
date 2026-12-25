using DafnyDart.Model;

namespace DafnyDart.Emit;

/// <summary>
/// Writes the Dart library: the header, the library doc comment, the import, the export and the declarations.
/// The layout is what <c>dart format</c> leaves alone; line breaks and indentation are its work.
/// </summary>
public sealed class LibraryEmitter {
  private readonly CompiledProgram program;
  private readonly NameTable names;
  private readonly TypeEmitter types;
  private readonly DocComments docs;

  /// <summary>Creates the emitter for a program that the checker accepted.</summary>
  public LibraryEmitter(CompiledProgram program, NameTable names) {
    this.program = program;
    this.names = names;
    types = new TypeEmitter(names, program.CodePoints);
    docs = new DocComments(program.Program.Options, names);
  }

  /// <summary>Returns the text of the library.</summary>
  public string Emit() {
    var functions = new FunctionEmitter(program, names, types, docs);
    var datatypes = new DatatypeEmitter(names, types, docs, functions);
    var newtypes = new NewtypeEmitter(names, types, docs);
    var declarations = program.Declarations.SelectMany<Declaration, string>(declaration => declaration switch {
      IndDatatypeDecl datatype => datatypes.Emit(datatype),
      NewtypeDecl newtype => [newtypes.Emit(newtype)],
      TypeSynonymDecl synonym and not SubsetTypeDecl =>
        [$"{docs.Of(synonym)}typedef {names.Of(synonym)} = {types.Written(synonym.Rhs)};"],
      Function function => [functions.Emit(function)],
      _ => throw new RefusalException(declaration.NameNode.Origin,
        $"declaration of kind {declaration.GetType().Name}", "the translator has no Dart for it"),
    }).ToList();

    // The import depends on what the declarations used, so they are written first.
    var parts = new List<string> { Header() };
    if (LibraryDoc() is { Length: > 0 } doc) {
      parts.Add($"{doc}library;");
    }

    if (types.UsesRuntime) {
      parts.Add("import 'package:dafny_values/dafny_values.dart';");
    }

    if (RuntimeExports.Of(program) is { Count: > 0 } exports) {
      parts.Add($"export 'package:dafny_values/dafny_values.dart' show {string.Join(", ", exports)};");
    }

    parts.AddRange(declarations);
    return string.Join("\n\n", parts) + "\n";
  }

  private string Header() {
    var source = System.IO.Path.GetFileName(program.Program.Compilation.RootSourceUris[0].LocalPath);
    // The source does not show the choice, so the file has to.
    var strings = program.CodePoints ? "// Strings: code points\n" : "";
    // Dafny prints it once and forgets it; the file has to say so for as long as it exists.
    var unverified = program.IsVerified ? "" : "// NOT VERIFIED: the proof was skipped with --no-verify\n";
    return $"""
      // GENERATED CODE - DO NOT MODIFY BY HAND
      //
      // Source: {source}
      // Translator: dafny_dart {Pins.Translator}
      // Dafny: {Pins.Dafny}
      {strings}{unverified}//
      // ignore_for_file: prefer_interpolation_to_compose_strings
      """;
  }

  // Only a module that is everything the source file declares speaks for the library.
  private string LibraryDoc() {
    var source = program.Program.Compilation.RootSourceUris[0];
    var declared = program.Program.DefaultModuleDef.TopLevelDecls
      .SelectMany(d => d is DefaultClassDecl defaultClass ? defaultClass.Members : new List<Declaration> { d }.AsEnumerable())
      .Where(d => source.Equals(d.Origin.Uri))
      .ToList();
    return declared is [LiteralModuleDecl module] ? docs.Of(module) : "";
  }
}
