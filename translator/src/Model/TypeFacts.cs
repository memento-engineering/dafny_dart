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

  /// <summary>
  /// Whether the type is <c>string</c>, that is <c>seq&lt;char&gt;</c>, also when another module only
  /// provides the synonym of <c>char</c> in it.
  /// </summary>
  public static bool IsString(Type type) => Expand(type) is SeqType seq && IsChar(seq.Arg);

  /// <summary>Whether the type is <c>char</c>, under any synonym.</summary>
  public static bool IsChar(Type type) => Expand(type) is CharType;

  /// <summary>
  /// The type without the synonyms in front of it, those that <see cref="StandsFor"/> reads included.
  /// </summary>
  internal static Type Expand(Type type) {
    type = type.NormalizeExpand();
    while (type is UserDefinedType user && StandsFor(user) is { } meant) {
      type = meant.NormalizeExpand();
    }

    return type;
  }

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
  public static bool ContainsNat(Type type) => Contains(type, IsNat, []);

  /// <summary>Whether a value of the datatype can hold a <c>nat</c> in a compiled field, at any depth.</summary>
  public static bool ContainsNat(DatatypeDecl datatype) => Contains(datatype, IsNat, [datatype]);

  /// <summary>
  /// Whether a value of the type can hold a <c>char</c>, at the same depths. A string does not count:
  /// no string holds anything but characters, however Dart made it.
  /// </summary>
  public static bool ContainsChar(Type type) => Contains(type, part => part is CharType, []);

  /// <summary>Whether a value of the datatype can hold a <c>char</c> in a compiled field, at the same depths.</summary>
  public static bool ContainsChar(DatatypeDecl datatype) => Contains(datatype, part => part is CharType, [datatype]);

  private static bool IsNat(Type type) => IsNat((type as UserDefinedType)?.ResolvedClass);

  private static bool Contains(Type type, System.Func<Type, bool> isSought, HashSet<TopLevelDecl> visited) {
    type = type.Normalize();
    if (IsString(type)) {
      return false;
    }

    if (isSought(type) || type.TypeArgs.Any(arg => Contains(arg, isSought, visited))) {
      return true;
    }

    var declaration = (type as UserDefinedType)?.ResolvedClass;
    if (declaration == null || !visited.Add(declaration)) {
      return false;
    }

    return declaration switch {
      TypeSynonymDeclBase synonym => Contains(synonym.Rhs, isSought, visited),
      DatatypeDecl datatype => Contains(datatype, isSought, visited),
      _ => false,
    };
  }

  private static bool Contains(DatatypeDecl datatype, System.Func<Type, bool> isSought, HashSet<TopLevelDecl> visited) =>
    datatype.Ctors.SelectMany(Datatypes.CompiledFields).Any(field => Contains(field.Type, isSought, visited));
}
