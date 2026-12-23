using DafnyDart.Model;

namespace DafnyDart.Check;

/// <summary>Decides for one declaration whether its kind and its shape are in the subset.</summary>
public sealed class DeclarationChecker {
  // Object.hash takes 20 arguments, and the first is the class.
  private const int MaxFields = 19;

  private readonly CompiledProgram program;
  private readonly Refusals refusals;

  /// <summary>Creates a checker that adds what it refuses to <paramref name="refusals"/>.</summary>
  public DeclarationChecker(CompiledProgram program, Refusals refusals) {
    this.program = program;
    this.refusals = refusals;
  }

  /// <summary>
  /// Refuses the declaration when it is outside the subset, once, and returns whether it did. Types
  /// in signatures and the bodies of functions are checked later.
  /// </summary>
  public bool Refuses(Declaration declaration) {
    return declaration switch {
      Function function => RefusesFunction(function),
      IndDatatypeDecl datatype => RefusesDatatype(datatype),
      NewtypeDecl newtype => RefusesNewtype(newtype),
      SubsetTypeDecl subset => Refuse(subset, $"subset type '{subset.Name}'",
        "its constraint would be invisible to Dart; use a bounded newtype or the base type"),
      TypeSynonymDecl synonym => synonym.TypeArgs.Count > 0
        && Refuse(synonym, $"type synonym '{synonym.Name}'", "type synonyms with type parameters are deferred"),
      CoDatatypeDecl codatatype => Refuse(codatatype, $"codatatype '{codatatype.Name}'",
        "only finite datatypes are compiled"),
      AbstractTypeDecl type => Refuse(type, $"type '{type.Name}'", "a type without a definition has no Dart"),
      TraitDecl trait => Refuse(trait, $"trait '{trait.Name}'",
        "classes, traits and the heap are outside the compiled subset"),
      IteratorDecl iterator => Refuse(iterator, $"iterator '{iterator.Name}'",
        "methods and statements are outside the compiled subset; write a function"),
      ClassDecl type => Refuse(type, $"class '{type.Name}'",
        "classes, traits and the heap are outside the compiled subset; use a datatype"),
      Constructor constructor => Refuse(constructor, $"constructor '{constructor.Name}'",
        "classes, traits and the heap are outside the compiled subset"),
      MethodOrConstructor method => Refuse(method, $"method '{method.Name}'",
        "methods and statements are outside the compiled subset; write a function"),
      ConstantField constant => Refuse(constant, $"constant '{constant.Name}'",
        "constants are deferred; write a function without parameters"),
      _ => Refuse(declaration, $"declaration of kind {declaration.GetType().Name}",
        "it is not on the translator's supported list"),
    };
  }

  private bool Refuse(Declaration declaration, string construct, string reason) {
    refusals.Add(declaration.NameNode.Origin, construct, reason);
    return true;
  }

  private bool RefusesFunction(Function function) {
    var problem =
      function.EnclosingClass is not DefaultClassDecl ? "it is declared inside a type, which is deferred; declare it in the module"
      : function.GetType() != typeof(Function) && function is not Predicate ? $"a {function.WhatKind} is not compiled"
      : function.ByMethodBody != null ? "it is a function by method, and methods are outside the compiled subset"
      : function.Body == null ? "it has no body"
      : function.Reads.Expressions is { Count: > 0 } ? "it has a reads clause, and the heap is outside the compiled subset"
      : function.Ins.Any(p => p.DefaultValue != null) ? "default parameter values are deferred"
      : function.Ins.Any(p => p.IsNameOnly) ? "it has a nameonly parameter, and Dart callers pass every argument by position"
      : function.TypeArgs.Any(p => p.TypeBounds.Count > 0) ? "a type parameter with a trait bound is not compiled"
      : null;
    return problem != null && Refuse(function, $"function '{function.Name}'", problem);
  }

  private bool RefusesDatatype(IndDatatypeDecl datatype) {
    var any = false;
    if (datatype.Traits.Count > 0 || datatype.TypeArgs.Any(p => p.TypeBounds.Count > 0)) {
      return Refuse(datatype, $"datatype '{datatype.Name}'", "traits are outside the compiled subset");
    }

    foreach (var ctor in datatype.Ctors) {
      any |= RefusesConstructor(ctor);
    }

    // Each member is a declaration of its own, and the datatype stays usable without it. The build
    // fails either way.
    foreach (var member in Datatypes.DeclaredMembers(datatype)) {
      Refuses(member);
    }

    return any;
  }

  private bool RefusesConstructor(DatatypeCtor ctor) {
    if (ctor.IsGhost) {
      return Refuse(ctor, $"ghost constructor '{ctor.Name}'", "erasing it would change the shape of the datatype");
    }

    var fields = Datatypes.CompiledFields(ctor).ToList();
    var problem =
      fields.Any(f => !f.HasName) ? "it has no name; every compiled field needs one"
      : fields.Count > MaxFields ? $"the constructor has more than {MaxFields} fields"
      : fields.Any(f => f.DefaultValue != null) ? "default values are deferred"
      : ctor.Formals.Any(f => f.IsNameOnly) ? "it is nameonly, and Dart callers pass every argument by position"
      : null;
    return problem != null && Refuse(ctor, $"field of constructor '{ctor.Name}'", problem);
  }

  private bool RefusesNewtype(NewtypeDecl newtype) {
    var range = NewtypeRange.Of(newtype);
    var problem =
      newtype.TypeArgs.Count > 0 || newtype.BaseType.NormalizeExpandKeepConstraints() is not IntType
        ? "its base type is not int, and only integer newtypes are compiled"
      : Datatypes.DeclaredMembers(newtype).Any() || newtype.Traits.Count > 0
        ? "it has members or extends a trait, which is deferred"
      : range == null
        ? "its constraint is not a range between two integer literals, such as 0 <= x < 100"
      : !range.IsExact
        ? $"its range is not within {-NewtypeRange.Exact} and {NewtypeRange.Exact}, where a Dart int is exact on the web"
      : null;
    return problem != null && Refuse(newtype, $"newtype '{newtype.Name}'", problem);
  }
}
