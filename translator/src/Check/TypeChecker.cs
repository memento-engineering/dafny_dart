using DafnyDart.Model;

namespace DafnyDart.Check;

/// <summary>Where a type stands, as far as a function type is concerned; see "Function values" in docs/subset.md.</summary>
public enum FunctionPlace {
  /// <summary>Where a function type may stand: in a private signature, a variable, a lambda or a synonym.</summary>
  Open,
  /// <summary>In a parameter of a public function, at any depth.</summary>
  PublicParameter,
  /// <summary>In the result of a public function, at any depth.</summary>
  PublicResult,
  /// <summary>A field of a datatype.</summary>
  Field,
  /// <summary>A component of a tuple.</summary>
  Tuple,
  /// <summary>What a sequence, set or map holds.</summary>
  Collection,
  /// <summary>A type argument of a function or a datatype.</summary>
  TypeArgument,
  /// <summary>Any other place.</summary>
  Elsewhere,
}

/// <summary>
/// The allowlist over types. One instance serves one declaration, and reports each unsupported type
/// once for it: a function over <c>char</c> is one mistake and not one for each variable. A function type
/// is reported once for each reason, because the reason depends on the place.
/// </summary>
public sealed class TypeChecker {
  private const string FunctionType = "function type";

  private readonly CompiledProgram program;
  private readonly Refusals refusals;
  private readonly ElementParameters elements;
  private readonly HashSet<(string Construct, string Reason)> reported = [];
  private bool signatureHasFunction;

  /// <summary>Creates a checker that adds what it refuses to <paramref name="refusals"/>.</summary>
  public TypeChecker(CompiledProgram program, Refusals refusals, ElementParameters elements) {
    this.program = program;
    this.refusals = refusals;
    this.elements = elements;
  }

  /// <summary>
  /// Refuses a type that is, or contains, an unsupported one. The position is the type's own when it
  /// was written in the source, and <paramref name="fallback"/> otherwise. <paramref name="place"/> is
  /// where the type stands. <paramref name="isInferred"/> says that nobody wrote the type: Dafny may then
  /// name the arrow <c>~&gt;</c> where nothing reads the heap. Returns whether the type is supported.
  /// </summary>
  public bool Check(Type type, IOrigin fallback, FunctionPlace place = FunctionPlace.Elsewhere, bool isInferred = false) {
    if (Problem(type, place, isInferred) is not { } problem) {
      return true;
    }

    var (at, construct, reason) = problem;
    // An inferred function type has the position of a place where it was written, which may well be allowed.
    var isWritten = at.Origin is { line: > 0 } origin && origin.Uri != null
      && (!isInferred || construct != FunctionType || Covers(fallback, origin));
    Report(isWritten ? at.Origin : fallback, construct, reason);
    return false;
  }

  private static bool Covers(IOrigin whole, IOrigin part) =>
    whole.Uri == part.Uri && whole.EntireRange is { StartToken: var first, EndToken: { } last }
      && first.pos <= part.pos && part.pos <= last.pos;

  /// <summary>
  /// Ends the signature of a function. A function type that was refused in it is the reason for the ones
  /// in the body, so those are not reported again.
  /// </summary>
  public void EndSignature() => signatureHasFunction = reported.Any(r => r.Construct == FunctionType);

  /// <summary>
  /// Refuses a type argument of a call that is unsupported, or that is <c>char</c> where the function
  /// holds a sequence of its type parameter. Returns whether all of them are supported.
  /// </summary>
  public bool CheckTypeArguments(FunctionCallExpr call) =>
    CheckTypeArguments(call, call.Function, Members.TypeArguments(call), Members.TypeArgumentsInScope(call));

  /// <summary>The same for a function that is used as a value.</summary>
  public bool CheckTypeArguments(MemberSelectExpr select, Function function) =>
    CheckTypeArguments(select, function, Members.TypeArguments(select, function), Members.TypeArgumentsInScope(select, function));

  private bool CheckTypeArguments(Expression use, Function function, IEnumerable<Type> written, IEnumerable<Type> inScope) {
    var supported = true;
    foreach (var argument in written) {
      supported &= Check(argument, use.Origin, FunctionPlace.TypeArgument, isInferred: true);
    }

    // The Dart of an instance function does not name the arguments for the datatype, but they count too.
    if (Members.TypeParametersInScope(function).Zip(inScope)
        .Any(pair => IsCharForElement(function, pair.First, pair.Second))) {
      var (construct, reason) = CharForElement(function.Name);
      Report(use.Origin, construct, reason);
      supported = false;
    }

    return supported;
  }

  private void Report(IOrigin origin, string construct, string reason) {
    if (!(signatureHasFunction && construct == FunctionType) && reported.Add((construct, reason))) {
      refusals.Add(origin, construct, reason);
    }
  }

  // Generic code writes seq<T> as a ValueSeq<T>, and seq<char> is a ValueString everywhere else.
  private bool IsCharForElement(Declaration holder, TypeParameter parameter, Type argument) =>
    program.CodePoints && TypeFacts.IsChar(argument) && elements.Contains(holder, parameter);

  private static (string Construct, string Reason) CharForElement(string name) => ($"type argument 'char' of '{name}'",
    $"'{name}' holds a sequence of its type parameter, and a string is a ValueString and not a ValueSeq; write '{name}' for string");

  private (Type Type, string Construct, string Reason)? Problem(Type type, FunctionPlace place, bool isInferred) {
    const string outside = "it is outside the compiled subset";
    type = type.Normalize();
    return type switch {
      BoolType or IntType or RealType => null,
      CharType when program.CodePoints => null,
      CharType => (type, "type 'char'",
        "only whole strings are compiled, because Dafny and Dart disagree on what a character is"),
      BitvectorType bits => (type, $"type 'bv{bits.Width}'", outside),
      BigOrdinalType => (type, "type 'ORDINAL'", outside),
      SeqType when TypeFacts.IsString(type) => null,
      SeqType or SetType { Finite: true } or MapType { Finite: true } =>
        FirstProblem(type.TypeArgs, Inside(place, FunctionPlace.Collection), isInferred),
      SetType => (type, "type 'iset'", outside),
      MapType => (type, "type 'imap'", outside),
      MultiSetType => (type, "type 'multiset'", outside),
      UserDefinedType user => Problem(user, place, isInferred),
      _ => (type, $"type '{type}'", "it is not on the translator's supported list"),
    };
  }

  private (Type Type, string Construct, string Reason)? Problem(UserDefinedType type, FunctionPlace place, bool isInferred) {
    if (place != FunctionPlace.Open && TypeFacts.StandsForArrow(type)) {
      return (type, FunctionType, ReasonAgainst(place));
    }

    if (TypeFacts.ArrowOf(type) is { } arrow) {
      return arrow.ReadsHeap && !isInferred
        ? (type, FunctionType, "an arrow written ~> can read the heap, which is outside the compiled subset; write -> or -->")
        : FirstProblem([.. arrow.Parameters, arrow.Result], place, isInferred);
    }

    if (TypeFacts.StandsFor(type) is { } meant) {
      return Problem(meant, place, isInferred);
    }

    var declaration = type.ResolvedClass;
    switch (declaration) {
      case TypeParameter:
        return null;
      case TupleTypeDecl { Dims: 0 }:
        return (type, "type '()'", "the empty tuple is deferred");
      case TupleTypeDecl tuple when tuple.ArgumentGhostness.Contains(true):
        return (type, "tuple", "it has a ghost component");
      case TupleTypeDecl:
        return FirstProblem(type.TypeArgs, Inside(place, FunctionPlace.Tuple), isInferred);
      case not null when TypeFacts.IsNat(declaration):
        return null;
      case NonNullTypeDecl nonNull:
        return Reference(type, nonNull.Class);
      case ClassLikeDecl reference:
        return Reference(type, reference);
      case not null when program.Contains(declaration):
        if (declaration.TypeArgs.Zip(type.TypeArgs).Any(pair => IsCharForElement(declaration, pair.First, pair.Second))) {
          var (construct, reason) = CharForElement(declaration.Name);
          return (type, construct, reason);
        }

        // The declaration itself is checked, or refused, where it stands.
        return FirstProblem(type.TypeArgs, Inside(place, FunctionPlace.TypeArgument), isInferred);
      default:
        return (type, $"type '{type.Name}'", "it is declared outside the translated program");
    }
  }

  private (Type, string, string)? FirstProblem(IEnumerable<Type> types, FunctionPlace place, bool isInferred) =>
    types.Select(type => Problem(type, place, isInferred)).FirstOrDefault(problem => problem != null);

  // The place of what a type holds. The public surface stays the reason at any depth.
  private static FunctionPlace Inside(FunctionPlace place, FunctionPlace holder) =>
    place is FunctionPlace.PublicParameter or FunctionPlace.PublicResult ? place : holder;

  private static string ReasonAgainst(FunctionPlace place) => place switch {
    FunctionPlace.PublicParameter =>
      "a parameter of a public function takes no function, because a closure written in Dart is not verified "
      + "and can throw, not return or answer differently for the same argument; "
      + "take data instead, or leave the function out of the module's default export set",
    FunctionPlace.PublicResult =>
      "a public function returns no function, because no proof covers a call of it from Dart; "
      + "return a value instead, or leave the function out of the module's default export set",
    FunctionPlace.Field =>
      "a field holds no function, because a datatype is compared by content and a function has only identity; "
      + "use a datatype that says which case is wanted",
    FunctionPlace.Tuple =>
      "a tuple holds no function, because a tuple is compared by content and a function has only identity; "
      + "pass the function on its own",
    FunctionPlace.Collection =>
      "a collection holds no function, because a collection is compared by content and a function has only identity; "
      + "use a datatype that says which case is wanted",
    FunctionPlace.TypeArgument =>
      "a type argument is no function type, because generic code may keep a value of its type parameter "
      + "in a field or a collection, which are compared by content; write the function for this function type",
    _ =>
      "a function type stands only in a parameter or the result of a private function, in a let variable, "
      + "in a parameter of a lambda, in a type synonym, and inside another function type that stands in one of these places",
  };

  private (Type, string, string)? Reference(Type type, ClassLikeDecl declaration) {
    if (program.Contains(declaration)) {
      return null; // refused where it is declared
    }

    const string reason = "classes, traits and the heap are outside the compiled subset";
    return declaration switch {
      ArrayClassDecl => (type, "type 'array'", "it is outside the compiled subset; use a seq"),
      TraitDecl => (type, $"trait '{declaration.Name}'", reason),
      _ => (type, $"class '{declaration.Name}'", reason),
    };
  }
}
