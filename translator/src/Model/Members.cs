namespace DafnyDart.Model;

/// <summary>
/// How a function declared in a datatype differs from one of the module. Only this class knows; for a
/// function of the module every answer is the one that leaves the function as it is.
/// </summary>
public static class Members {
  /// <summary>The datatype that a function is declared in, or null for a function of the module.</summary>
  public static DatatypeDecl? DatatypeOf(Function function) => function.EnclosingClass as DatatypeDecl;

  /// <summary>Whether the function becomes a static method: it is declared <c>static</c> in a datatype.</summary>
  public static bool IsStatic(Function function) => DatatypeOf(function) != null && function.IsStatic;

  /// <summary>
  /// The value that an instance function of a datatype is called on, or null for any other call. The
  /// value in front of a static call is never looked at, because Dart does not get it.
  /// </summary>
  public static Expression? Receiver(FunctionCallExpr call) =>
    DatatypeOf(call.Function) != null && !IsStatic(call.Function) ? call.Receiver : null;

  /// <summary>The same for a function that is used as a value, as in <c>x.F</c>.</summary>
  public static Expression? Receiver(MemberSelectExpr select, Function function) =>
    DatatypeOf(function) != null && !IsStatic(function) ? select.Obj : null;

  /// <summary>
  /// The type parameters that the Dart declares on the function. Those of a class are not in scope in
  /// its static methods, so such a method declares them again, ahead of its own.
  /// </summary>
  public static IEnumerable<TypeParameter> TypeParameters(Function function) =>
    IsStatic(function) ? TypeParametersInScope(function) : function.TypeArgs;

  /// <summary>The type arguments of a call, one for each of <see cref="TypeParameters"/>.</summary>
  public static IEnumerable<Type> TypeArguments(FunctionCallExpr call) =>
    IsStatic(call.Function) ? TypeArgumentsInScope(call) : call.TypeApplication_JustFunction;

  /// <summary>The same for a function that is used as a value.</summary>
  public static IEnumerable<Type> TypeArguments(MemberSelectExpr select, Function function) =>
    IsStatic(function) ? TypeArgumentsInScope(select, function) : select.TypeApplicationJustMember;

  /// <summary>Every type parameter that the body of the function can name.</summary>
  public static IEnumerable<TypeParameter> TypeParametersInScope(Function function) =>
    (DatatypeOf(function)?.TypeArgs ?? []).Concat(function.TypeArgs);

  /// <summary>The type arguments of a call, one for each of <see cref="TypeParametersInScope"/>.</summary>
  public static IEnumerable<Type> TypeArgumentsInScope(FunctionCallExpr call) =>
    (DatatypeOf(call.Function) != null ? call.TypeApplication_AtEnclosingClass : []).Concat(call.TypeApplication_JustFunction);

  /// <summary>The same for a function that is used as a value.</summary>
  public static IEnumerable<Type> TypeArgumentsInScope(MemberSelectExpr select, Function function) =>
    (DatatypeOf(function) != null ? select.TypeApplicationAtEnclosingClass : []).Concat(select.TypeApplicationJustMember);
}
