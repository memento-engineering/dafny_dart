namespace DafnyDart.Model;

/// <summary>The Dart shape of a datatype; see "Datatypes" in docs/subset.md.</summary>
public enum DatatypeShape {
  /// <summary>No type parameters and no compiled constructor argument: a Dart enum.</summary>
  Enum,

  /// <summary>One constructor: one final class named after the type.</summary>
  Record,

  /// <summary>A sealed class with a final class for each constructor.</summary>
  Sealed,
}

/// <summary>Facts about datatypes that the checker and the emitter share.</summary>
public static class Datatypes {
  /// <summary>The shape of a datatype.</summary>
  public static DatatypeShape ShapeOf(DatatypeDecl datatype) =>
    datatype.TypeArgs.Count == 0 && datatype.Ctors.All(ctor => !CompiledFields(ctor).Any()) ? DatatypeShape.Enum
    : datatype.Ctors.Count == 1 ? DatatypeShape.Record
    : DatatypeShape.Sealed;

  /// <summary>The constructor arguments that are not ghost.</summary>
  public static IEnumerable<Formal> CompiledFields(DatatypeCtor ctor) => ctor.Formals.Where(field => !field.IsGhost);

  /// <summary>The constructor that a discriminator such as <c>x.Some?</c> tests for.</summary>
  public static DatatypeCtor TestedBy(MemberSelectExpr discriminator) =>
    ((DatatypeDecl)discriminator.Member.EnclosingClass).Ctors.Single(c => c.QueryField == discriminator.Member);

  /// <summary>
  /// Whether Dart takes a switch statement over the type for exhaustive once its cases are. It does so
  /// for a sealed class, an enum, a bool and a record of those, and for no other type.
  /// </summary>
  public static bool IsAlwaysExhaustive(Type type) =>
    type.IsBoolType || type.NormalizeExpand() is UserDefinedType { ResolvedClass: DatatypeDecl datatype } user
      && (datatype is TupleTypeDecl ? user.TypeArgs.All(IsAlwaysExhaustive) : ShapeOf(datatype) != DatatypeShape.Record);

  /// <summary>Whether every constructor of the datatype has a compiled field of this name.</summary>
  public static bool IsInEveryConstructor(DatatypeDecl datatype, string field) =>
    datatype.Ctors.All(ctor => CompiledFields(ctor).Any(f => f.Name == field));

  /// <summary>The compiled members the author declared inside a type, without the ones Dafny adds.</summary>
  public static IEnumerable<MemberDecl> DeclaredMembers(TopLevelDeclWithMembers type) =>
    type.Members.Where(member => !member.IsGhost && member is not SpecialField);
}
