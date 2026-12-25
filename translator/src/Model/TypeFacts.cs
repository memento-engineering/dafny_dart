namespace DafnyDart.Model;

/// <summary>Questions about resolved Dafny types that the checker and the emitter share.</summary>
public static class TypeFacts {
  /// <summary>The bounded newtype behind a type, or null.</summary>
  public static NewtypeDecl? Newtype(Type type) =>
    (type.NormalizeExpand() as UserDefinedType)?.ResolvedClass as NewtypeDecl;

  /// <summary>Whether the type is <c>int</c> or <c>nat</c>, under any synonym.</summary>
  public static bool IsBigInt(Type type) => type.NormalizeExpand() is IntType;

  /// <summary>Whether the type is an integer of either kind.</summary>
  public static bool IsInteger(Type type) => IsBigInt(type) || Newtype(type) != null;

  /// <summary>
  /// Whether the type is <c>real</c>, under any synonym. A newtype over <c>real</c> is not one.
  /// </summary>
  public static bool IsReal(Type type) => type.NormalizeExpand() is RealType;

  /// <summary>Whether the type is <c>string</c>, that is <c>seq&lt;char&gt;</c>.</summary>
  public static bool IsString(Type type) =>
    type.NormalizeExpand() is SeqType seq && seq.Arg.NormalizeExpand() is CharType;

  /// <summary>Whether the declaration is Dafny's built-in subset type <c>nat</c>.</summary>
  public static bool IsNat(TopLevelDecl? declaration) =>
    declaration is SubsetTypeDecl { Name: "nat", EnclosingModuleDefinition.Name: "_System" };

  /// <summary>
  /// The type that a built-in synonym stands for, as <c>string</c> stands for <c>seq&lt;char&gt;</c>,
  /// or null for any other declaration. A module sees a type that another module only provides
  /// through such a stand-in too.
  /// </summary>
  public static Type? StandsFor(UserDefinedType type) => type.ResolvedClass switch {
    InternalTypeSynonymDecl provided => provided.RhsWithArgumentIgnoringScope(type.TypeArgs),
    TypeSynonymDecl { EnclosingModuleDefinition.Name: "_System" } builtIn when builtIn is not SubsetTypeDecl => builtIn.Rhs,
    _ => null,
  };

  /// <summary>
  /// Whether a value of the type can hold a <c>nat</c>, at any depth: in type arguments, tuple
  /// components, synonyms and the compiled fields of datatypes.
  /// </summary>
  public static bool ContainsNat(Type type) => ContainsNat(type, []);

  /// <summary>Whether a value of the datatype can hold a <c>nat</c> in a compiled field, at any depth.</summary>
  public static bool ContainsNat(DatatypeDecl datatype) => ContainsNat(datatype, [datatype]);

  private static bool ContainsNat(Type type, HashSet<TopLevelDecl> visited) {
    type = type.Normalize();
    if (type.TypeArgs.Any(arg => ContainsNat(arg, visited))) {
      return true;
    }

    var declaration = (type as UserDefinedType)?.ResolvedClass;
    if (IsNat(declaration)) {
      return true;
    }

    if (declaration == null || !visited.Add(declaration)) {
      return false;
    }

    return declaration switch {
      TypeSynonymDeclBase synonym => ContainsNat(synonym.Rhs, visited),
      DatatypeDecl datatype => ContainsNat(datatype, visited),
      _ => false,
    };
  }

  private static bool ContainsNat(DatatypeDecl datatype, HashSet<TopLevelDecl> visited) =>
    datatype.Ctors.SelectMany(Datatypes.CompiledFields).Any(field => ContainsNat(field.Type, visited));
}
