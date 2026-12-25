namespace DafnyDart.Model;

/// <summary>The Dart shape of a datatype; see "Datatypes" in docs/subset.md.</summary>
public enum DatatypeShape {
  /// <summary>
  /// No type parameters and no compiled constructor argument: a Dart enum, unless the datatype is only
  /// provided, because an enum always shows its values.
  /// </summary>
  Enum,

  /// <summary>One constructor, with a type parameter or a compiled argument: one final class named after the type.</summary>
  Record,

  /// <summary>
  /// Any other datatype, and one that would be an enum but is only provided: a sealed class with a final
  /// class for each constructor.
  /// </summary>
  Sealed,
}

/// <summary>Facts about datatypes that the checker and the emitter share.</summary>
public static class Datatypes {
  /// <summary>
  /// The attribute with which an author asks for the conversions of a datatype from and to a nullable
  /// Dart value.
  /// </summary>
  public const string NullableAttribute = "dart_nullable";

  /// <summary>The Dart name of the constructor that a marked datatype gets, from a nullable value.</summary>
  public const string FromNullable = "fromNullable";

  /// <summary>The Dart name of the getter that a marked datatype gets, to a nullable value.</summary>
  public const string OrNull = "orNull";

  /// <summary>Whether the author marked the datatype with <see cref="NullableAttribute"/>.</summary>
  public static bool IsNullable(DatatypeDecl datatype) => Attributes.Contains(datatype.Attributes, NullableAttribute);

  /// <summary>
  /// The shape of a datatype. <see cref="CompiledProgram.ShapeOf"/> knows whether it is only provided.
  /// </summary>
  public static DatatypeShape ShapeOf(DatatypeDecl datatype, bool isProvidedOnly) =>
    IsRecord(datatype) ? DatatypeShape.Record
    : HasOnlyConstants(datatype) && !isProvidedOnly ? DatatypeShape.Enum
    : DatatypeShape.Sealed;

  /// <summary>Whether the shape is a record, which the declaration alone decides.</summary>
  public static bool IsRecord(DatatypeDecl datatype) => datatype.Ctors.Count == 1 && !HasOnlyConstants(datatype);

  private static bool HasOnlyConstants(DatatypeDecl datatype) =>
    datatype.TypeArgs.Count == 0 && datatype.Ctors.All(ctor => !CompiledFields(ctor).Any());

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
      && (datatype is TupleTypeDecl ? user.TypeArgs.All(IsAlwaysExhaustive) : !IsRecord(datatype));

  /// <summary>Whether every constructor of the datatype has a compiled field of this name.</summary>
  public static bool IsInEveryConstructor(DatatypeDecl datatype, string field) =>
    datatype.Ctors.All(ctor => CompiledFields(ctor).Any(f => f.Name == field));

  /// <summary>The compiled members the author declared inside a type, without the ones Dafny adds.</summary>
  public static IEnumerable<MemberDecl> DeclaredMembers(TopLevelDeclWithMembers type) =>
    type.Members.Where(member => !member.IsGhost && member is not SpecialField);

  /// <summary>The compiled functions declared in a datatype, in source order.</summary>
  public static IEnumerable<Function> Functions(DatatypeDecl datatype) => DeclaredMembers(datatype).OfType<Function>();
}
