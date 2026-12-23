using DafnyDart.Model;

namespace DafnyDart.Check;

/// <summary>
/// The allowlist over types. One instance serves one declaration, and reports each unsupported type
/// once for it: a function over <c>real</c> is one mistake and not one for each variable.
/// </summary>
public sealed class TypeChecker {
  private readonly CompiledProgram program;
  private readonly Refusals refusals;
  private readonly HashSet<string> reported = [];

  /// <summary>Creates a checker that adds what it refuses to <paramref name="refusals"/>.</summary>
  public TypeChecker(CompiledProgram program, Refusals refusals) {
    this.program = program;
    this.refusals = refusals;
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

    if (reported.Add(problem.Construct)) {
      refusals.Add(problem.Type.Origin is { line: > 0 } written && written.Uri != null ? written : fallback,
        problem.Construct, problem.Reason);
    }

    return false;
  }

  private (Type Type, string Construct, string Reason)? Problem(Type type) {
    const string outside = "it is outside the compiled subset";
    type = type.Normalize();
    return type switch {
      BoolType or IntType => null,
      CharType => (type, "type 'char'",
        "only whole strings are compiled, because Dafny and Dart disagree on what a character is"),
      RealType => (type, "type 'real'", "reals are outside the compiled subset"),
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
