using DafnyDart.Model;

namespace DafnyDart.Check;

/// <summary>
/// The allowlist over types. One instance serves one declaration, and reports each unsupported type
/// once for it: a function over <c>char</c> is one mistake and not one for each variable.
/// </summary>
public sealed class TypeChecker {
  private readonly CompiledProgram program;
  private readonly Refusals refusals;
  private readonly ElementParameters elements;
  private readonly HashSet<string> reported = [];

  /// <summary>Creates a checker that adds what it refuses to <paramref name="refusals"/>.</summary>
  public TypeChecker(CompiledProgram program, Refusals refusals, ElementParameters elements) {
    this.program = program;
    this.refusals = refusals;
    this.elements = elements;
  }

  /// <summary>
  /// Refuses a type that is, or contains, an unsupported one. The position is the type's own when it
  /// was written in the source, and <paramref name="fallback"/> otherwise. Returns whether the type
  /// is supported.
  /// </summary>
  public bool Check(Type type, IOrigin fallback) {
    if (Problem(type) is not { } problem) {
      return true;
    }

    var (at, construct, reason) = problem;
    Report(at.Origin is { line: > 0 } written && written.Uri != null ? written : fallback, construct, reason);
    return false;
  }

  /// <summary>
  /// Refuses a type argument of a call that is unsupported, or that is <c>char</c> where the function
  /// holds a sequence of its type parameter. Returns whether all of them are supported.
  /// </summary>
  public bool CheckTypeArguments(FunctionCallExpr call) {
    var supported = true;
    foreach (var argument in Members.TypeArguments(call)) {
      supported &= Check(argument, call.Origin);
    }

    // The Dart of an instance call does not name the arguments for the datatype, but they count too.
    if (Members.TypeParametersInScope(call.Function).Zip(Members.TypeArgumentsInScope(call))
        .Any(pair => IsCharForElement(call.Function, pair.First, pair.Second))) {
      var (construct, reason) = CharForElement(call.Function.Name);
      Report(call.Origin, construct, reason);
      supported = false;
    }

    return supported;
  }

  private void Report(IOrigin origin, string construct, string reason) {
    if (reported.Add(construct)) {
      refusals.Add(origin, construct, reason);
    }
  }

  // Generic code writes seq<T> as a ValueSeq<T>, and seq<char> is a ValueString everywhere else.
  private bool IsCharForElement(Declaration holder, TypeParameter parameter, Type argument) =>
    program.CodePoints && TypeFacts.IsChar(argument) && elements.Contains(holder, parameter);

  private static (string Construct, string Reason) CharForElement(string name) => ($"type argument 'char' of '{name}'",
    $"'{name}' holds a sequence of its type parameter, and a string is a ValueString and not a ValueSeq; write '{name}' for string");

  private (Type Type, string Construct, string Reason)? Problem(Type type) {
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
      SeqType seq => Problem(seq.Arg),
      SetType { Finite: true } set => Problem(set.Arg),
      SetType => (type, "type 'iset'", outside),
      MapType { Finite: true } map => Problem(map.Domain) ?? Problem(map.Range),
      MapType => (type, "type 'imap'", outside),
      MultiSetType => (type, "type 'multiset'", outside),
      UserDefinedType user => Problem(user),
      _ => (type, $"type '{type}'", "it is not on the translator's supported list"),
    };
  }

  private (Type Type, string Construct, string Reason)? Problem(UserDefinedType type) {
    if (type.IsArrowType) {
      return (type, "function value", "function types are outside the compiled subset; write a named function");
    }

    if (TypeFacts.StandsFor(type) is { } meant) {
      return Problem(meant);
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
        return Arguments(type);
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

        return Arguments(type); // checked, or refused, where it is declared
      default:
        return (type, $"type '{type.Name}'", "it is declared outside the translated program");
    }
  }

  private (Type, string, string)? Arguments(UserDefinedType type) =>
    type.TypeArgs.Select(Problem).FirstOrDefault(problem => problem != null);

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
