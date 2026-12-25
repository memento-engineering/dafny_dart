using DafnyDart.Model;
using BigDec = Microsoft.BaseTypes.BigDec;
using ResolvedOp = Microsoft.Dafny.BinaryExpr.ResolvedOpcode;

namespace DafnyDart.Check;

/// <summary>
/// The allowlist over the compiled expressions of one function. <see cref="Visit"/> has one case for
/// each supported kind of node, and everything else ends in its default case, which refuses.
/// </summary>
public sealed class ExpressionChecker {
  private readonly CompiledProgram program;
  private readonly Refusals refusals;
  private readonly HashSet<Declaration> refused;
  private readonly TypeChecker types;
  private readonly Expression body;
  private readonly Erasure erasure;
  private readonly NameTable names;
  private readonly VariableScope scope;
  private readonly KnownConstructors known;

  /// <summary>Creates a checker for the body of one accepted function.</summary>
  public ExpressionChecker(CompiledProgram program, Refusals refusals, HashSet<Declaration> refused, NameTable names,
    TypeChecker types, Function function) {
    this.program = program;
    this.refusals = refusals;
    this.refused = refused;
    this.types = types;
    body = function.Body!;
    erasure = new Erasure(function);
    this.names = names;
    scope = new VariableScope(function, names, refusals, erasure.Loop is { HasAccumulator: true });
    known = new KnownConstructors(program, erasure);
  }

  /// <summary>Checks the body of the function.</summary>
  public void CheckBody() => Visit(body, statement: true);

  private void Refuse(Expression expr, string construct, string reason) => refusals.Add(expr.Origin, construct, reason);

  private void Visit(Expression expr) => Visit(expr, statement: false);

  /// <summary>
  /// Checks one expression. <paramref name="statement"/> says whether it stands where the Dart can
  /// be a statement, which is the only place for a let.
  /// </summary>
  private void Visit(Expression expr, bool statement) {
    expr = erasure.Strip(expr);

    // A use of a refused declaration is not refused again; only the receiver and the arguments are news.
    switch (expr) {
      case FunctionCallExpr call when IsRefused(call.Function):
        VisitReceiver(call);
        VisitAll(Erasure.CompiledArguments(call.Function.Ins, call.Args).Where(a => a is not DefaultValueExpression));
        return;
      case DatatypeValue value when refused.Contains(value.Ctor!.EnclosingDatatype!):
        VisitAll(Erasure.CompiledArguments(value.Ctor.Formals, value.Arguments).Where(a => a is not DefaultValueExpression));
        return;
      case MemberSelectExpr select when refused.Contains(select.Member)
          || select.Member.EnclosingClass is { } type && refused.Contains(type):
        return;
      case LambdaExpr { Reads.Expressions.Count: > 0 }:
        Refuse(expr, "function value",
          "a lambda with a reads clause can read the heap, which is outside the compiled subset; leave the clause out");
        return;
    }

    if (!CheckType(expr)) {
      return;
    }

    switch (expr) {
      case LiteralExpr literal: VisitLiteral(literal); break;
      case IdentifierExpr id when !id.Var.IsGhost: break;
      case ThisExpr: break;
      case NegationExpression negation: Visit(negation.E); break;
      case UnaryOpExpr unary: VisitUnary(unary); break;
      case BinaryExpr when statement && erasure.Loop?.Split(expr) is { } operands:
        // The operand that leads to the recursive call follows the other one as statements.
        Visit(operands.Collected);
        Visit(operands.Tail, statement: true);
        break;
      case BinaryExpr binary: VisitBinary(binary); break;
      case ConversionExpr conversion: VisitConversion(conversion); break;
      case ITEExpr { IsBindingGuard: false } conditional:
        Visit(conditional.Test);
        var learned = known.From(conditional.Test);
        RefuseDeadCode(conditional.Test, learned.WhenTrue == null || learned.WhenFalse == null);
        known.With(learned.WhenTrue, () => Visit(conditional.Thn, statement));
        known.With(learned.WhenFalse, () => Visit(conditional.Els, statement));
        break;
      case LetExpr let: VisitLet(let, statement); break;
      case NestedMatchExpr match: VisitMatch(match, statement); break;
      case FunctionCallExpr call: VisitCall(call); break;
      case ApplyExpr call: VisitAll(call.Args.Prepend(call.Function)); break;
      case LambdaExpr lambda: VisitLambda(lambda); break;
      case DatatypeValue value: VisitAll(Erasure.CompiledArguments(value.Ctor!.Formals, value.Arguments)); break;
      case MemberSelectExpr select: VisitMember(select); break;
      case SeqDisplayExpr display: VisitAll(display.Elements); break;
      case SetDisplayExpr display: VisitAll(display.Elements); break;
      case MapDisplayExpr display: VisitMapDisplay(display); break;
      case SeqSelectExpr select: VisitSelect(select); break;
      case SeqUpdateExpr update: VisitUpdate(update); break;
      case QuantifierExpr quantifier: VisitComprehension(quantifier); break;
      case SetComprehension { Finite: true } comprehension: VisitComprehension(comprehension); break;
      default: RefuseKind(expr); break;
    }
  }

  // The type of an expression is Dafny's own, so an arrow in it is not one that the author wrote.
  private bool CheckType(Expression expr) => types.Check(expr.Type, expr.Origin, FunctionPlace.Open, isInferred: true);

  // Dafny infers the type of a variable that the author wrote none for.
  private bool CheckType(BoundVar variable, FunctionPlace place) =>
    types.Check(variable.Type, variable.Origin, place, isInferred: !variable.IsTypeExplicit);

  // The functions of a refused type are refused along with it.
  private bool IsRefused(Function function) =>
    refused.Contains(function) || function.EnclosingClass is { } type && refused.Contains(type);

  private void VisitReceiver(FunctionCallExpr call) {
    if (Members.Receiver(call) is { } receiver) {
      Visit(receiver);
    }
  }

  private void VisitAll(IEnumerable<Expression> expressions) {
    foreach (var expr in expressions) {
      Visit(expr);
    }
  }

  // Dart's analyzer reports code that a constant condition cuts off.
  private void RefuseDeadCode(Expression condition, bool isConstant) {
    if (isConstant) {
      Refuse(condition, "constant condition",
        "it always has the same value, so a part of the Dart would be dead code; leave the condition out");
    }
  }

  private void VisitMapDisplay(MapDisplayExpr display) {
    VisitAll(display.Elements.SelectMany(e => new[] { e.A, e.B }));
    var constants = new HashSet<string>();
    foreach (var key in display.Elements.Select(e => e.A)) {
      if (Constant(key) is { } constant && !constants.Add(constant)) {
        Refuse(key, "map display", "it has this key twice, which Dart reports as a mistake; keep only the last entry");
      }
    }
  }

  // The keys that are constants in the Dart as well. A character is one, however it is spelled. A number is
  // not one there, and neither is a ValueString.
  private string? Constant(Expression expr) => erasure.Strip(expr) switch {
    StringLiteralExpr literal => program.CodePoints ? null : Emit.StringLiteral.Of(literal),
    LiteralExpr { Value: bool value } => value.ToString(),
    var key when program.CodePoints && TypeFacts.IsChar(key.Type) => Literals.Character(key)?.ToString(),
    DatatypeValue { Ctor.EnclosingDatatype: TupleTypeDecl } tuple =>
      tuple.Arguments.Select(Constant).ToList() is var parts && !parts.Contains(null) ? $"({string.Join(", ", parts)})" : null,
    DatatypeValue { Ctor: { } ctor } when !Datatypes.CompiledFields(ctor).Any() => ctor.Name,
    _ => null,
  };

  // The nodes that get a phrase of their own, and the default for all the others.
  private void RefuseKind(Expression expr) {
    switch (expr) {
      case MapComprehension:
        Refuse(expr, "map comprehension", "map comprehensions are deferred");
        break;
      case SeqConstructionExpr:
        Refuse(expr, "sequence construction", "sequence constructions are deferred; write a recursive function");
        break;
      case DatatypeUpdateExpr:
        Refuse(expr, "datatype update", "datatype updates are deferred; construct the value");
        break;
      case TypeTestExpr:
        Refuse(expr, "type test", "'is' is outside the compiled subset; use a datatype and match");
        break;
      case StmtExpr { S: AssumeStmt }:
        break; // the check of the proof refuses every assume
      case StmtExpr stmt:
        Refuse(expr, $"expression of kind {stmt.S.GetType().Name}",
          "the statement in front of the expression is not a proof step that can be erased");
        break;
      default:
        Refuse(expr, $"expression of kind {expr.GetType().Name}", "it is not on the translator's supported list");
        break;
    }
  }

  private void VisitLiteral(LiteralExpr literal) {
    var supported = literal is StringLiteralExpr || (literal is CharLiteralExpr && program.CodePoints)
      || (literal.GetType() == typeof(LiteralExpr) && literal.Value is bool or BigInteger or BigDec);
    if (!supported) {
      RefuseKind(literal);
    }
  }

  private void VisitUnary(UnaryOpExpr unary) {
    switch (unary.ResolvedOp) {
      case UnaryOpExpr.ResolvedOpcode.BoolNot:
        Visit(unary.E);
        break;
      case UnaryOpExpr.ResolvedOpcode.SeqLength when TypeFacts.IsString(unary.E.Type) && !program.CodePoints:
        Refuse(unary, "string length", StringReason);
        break;
      case UnaryOpExpr.ResolvedOpcode.SeqLength:
      case UnaryOpExpr.ResolvedOpcode.SetCard:
      case UnaryOpExpr.ResolvedOpcode.MapCard:
        Visit(unary.E);
        break;
      default:
        RefuseKind(unary);
        break;
    }
  }

  // Without --code-points only: a ValueString counts as Dafny does.
  private const string StringReason = "Dafny counts the Unicode scalar values of a string and Dart counts UTF-16 code units";

  private void VisitBinary(BinaryExpr binary) {
    switch (binary.ResolvedOp) {
      case ResolvedOp.And or ResolvedOp.Or or ResolvedOp.Imp:
        Visit(binary.E0);
        // The right side runs only after one outcome of the left side.
        var learned = known.From(binary.E0);
        var before = binary.ResolvedOp == ResolvedOp.Or ? learned.WhenFalse : learned.WhenTrue;
        RefuseDeadCode(binary.E0, before == null);
        known.With(before, () => Visit(binary.E1));
        break;
      case ResolvedOp.EqCommon or ResolvedOp.NeqCommon when known.AreUnrelated(binary.E0, binary.E1):
        Refuse(binary, "equality", "Dart knows that the two sides have different constructors, so it is a constant; leave it out");
        break;
      case ResolvedOp.Iff:
      case ResolvedOp.EqCommon or ResolvedOp.SetEq or ResolvedOp.SeqEq or ResolvedOp.MapEq:
      case ResolvedOp.NeqCommon or ResolvedOp.SetNeq or ResolvedOp.SeqNeq or ResolvedOp.MapNeq:
      case ResolvedOp.Concat:
      case ResolvedOp.InSet or ResolvedOp.NotInSet or ResolvedOp.InMap or ResolvedOp.NotInMap:
      case ResolvedOp.Union or ResolvedOp.Intersection or ResolvedOp.SetDifference or ResolvedOp.Subset:
        VisitAll([binary.E0, binary.E1]);
        break;
      case ResolvedOp.LtChar or ResolvedOp.LeChar or ResolvedOp.GtChar or ResolvedOp.GeChar when program.CodePoints:
        VisitAll([binary.E0, binary.E1]);
        break;
      case ResolvedOp.Add or ResolvedOp.Sub when program.CodePoints && TypeFacts.IsChar(binary.E0.Type):
        Refuse(binary, "character arithmetic",
          "+ and - on characters are deferred; convert to int and back, as in (c as int + 1) as char");
        break;
      case ResolvedOp.Lt or ResolvedOp.Le or ResolvedOp.Gt or ResolvedOp.Ge:
      case ResolvedOp.Add or ResolvedOp.Sub or ResolvedOp.Mul or ResolvedOp.Div or ResolvedOp.Mod:
        // An operand of another numeric type is refused for its type.
        if (CheckType(binary.E0) && !IsNumber(binary.E0.Type)) {
          RefuseKind(binary);
        } else {
          VisitAll([binary.E0, binary.E1]);
        }

        break;
      case ResolvedOp.InSeq or ResolvedOp.NotInSeq:
        if (TypeFacts.IsString(binary.E1.Type) && !program.CodePoints) {
          Refuse(binary, "string membership", StringReason);
        } else {
          VisitAll([binary.E0, binary.E1]);
        }

        break;
      case ResolvedOp.Prefix or ResolvedOp.ProperPrefix:
        if (TypeFacts.IsString(binary.E0.Type) && program.CodePoints) {
          VisitAll([binary.E0, binary.E1]);
        } else if (TypeFacts.IsString(binary.E0.Type)) {
          Refuse(binary, "string comparison", StringReason);
        } else {
          Refuse(binary, "sequence comparison", "prefix comparisons are deferred");
        }

        break;
      case ResolvedOp.ProperSubset or ResolvedOp.Superset or ResolvedOp.ProperSuperset or ResolvedOp.Disjoint:
        Refuse(binary, "set comparison", "only <= and == are compiled");
        break;
      case ResolvedOp.MapMerge or ResolvedOp.MapSubtraction:
        Refuse(binary, "map operation", "only lookup, in, update, Keys and |m| are compiled");
        break;
      default:
        RefuseKind(binary);
        break;
    }
  }

  private void VisitConversion(ConversionExpr conversion) {
    if (IsConvertible(conversion.E.Type) && IsConvertible(conversion.ToType)) {
      Visit(conversion.E);
    } else {
      Refuse(conversion, "conversion",
        $"only conversions between int, real{(program.CodePoints ? ", char" : "")} and bounded newtypes are compiled");
    }
  }

  private bool IsConvertible(Type type) => IsNumber(type) || (program.CodePoints && TypeFacts.IsChar(type));

  private static bool IsNumber(Type type) => TypeFacts.IsInteger(type) || TypeFacts.IsReal(type);

  private void VisitCall(FunctionCallExpr call) {
    if (!program.Contains(call.Function) || call.IsByMethodCall) {
      Refuse(call, $"function '{call.Function.Name}'", "it is declared outside the translated program");
      return;
    }

    if (!types.CheckTypeArguments(call) && program.CodePoints) {
      return;
    }

    VisitReceiver(call);
    VisitAll(Erasure.CompiledArguments(call.Function.Ins, call.Args));
  }

  // The body of a lambda is a body of its own, so it may start with a let.
  private void VisitLambda(LambdaExpr lambda) {
    var mark = scope.Enter();
    foreach (var parameter in lambda.BoundVars) {
      CheckType(parameter, FunctionPlace.Open);
      scope.Declare(parameter);
    }

    Visit(lambda.Body, statement: true);
    scope.Leave(mark);
  }

  private void VisitFunctionValue(MemberSelectExpr select, Function function) {
    if (!program.Contains(function)) {
      Refuse(select, $"function '{function.Name}'", "it is declared outside the translated program");
      return;
    }

    if (function.Ins.FirstOrDefault(p => !p.IsGhost && p.IsNameOnly) is { } named) {
      Refuse(select, $"function value '{function.Name}'",
        $"it has the named parameter '{named.Name}', and the positional type of a function value cannot name it; "
        + $"write a lambda that calls '{function.Name}' instead");
    }

    types.CheckTypeArguments(select, function);
    if (Members.Receiver(select, function) is { } receiver) {
      Visit(receiver);
    }
  }

  private void VisitMember(MemberSelectExpr select) {
    switch (select.Member) {
      case { IsGhost: true }:
        RefuseKind(select);
        break;
      case Function function:
        VisitFunctionValue(select, function);
        break;
      case DatatypeDiscriminator when known.Of(select.Obj) == Datatypes.TestedBy(select):
        Refuse(select, $"discriminator '{select.Member.Name}'",
          "Dart knows the constructor here already, so the test is always true; leave it out");
        break;
      case DatatypeDiscriminator:
        Visit(select.Obj);
        break;
      case DatatypeDestructor { EnclosingClass: DatatypeDecl datatype } field:
        if (datatype is TupleTypeDecl || Datatypes.IsInEveryConstructor(datatype, field.Name)) {
          Visit(select.Obj);
        } else {
          Refuse(select, $"field access '{field.Name}'",
            $"not every constructor of '{datatype.Name}' has the field, and Dart cannot see the proof that this value does; use match");
        }

        break;
      case SpecialField { SpecialId: SpecialField.ID.Keys or SpecialField.ID.Floor }:
        Visit(select.Obj);
        break;
      case SpecialField { SpecialId: SpecialField.ID.Values or SpecialField.ID.Items }:
        Refuse(select, "map operation", "only lookup, in, update, Keys and |m| are compiled");
        break;
      default:
        RefuseKind(select);
        break;
    }
  }

  private void VisitSelect(SeqSelectExpr select) {
    var isString = TypeFacts.IsString(select.Seq.Type);
    var isMap = select.Seq.Type.AsMapType != null;
    if (!CheckType(select.Seq)) {
      // the collection itself is refused
    } else if (isString && !program.CodePoints) {
      Refuse(select, select.SelectOne ? "string index" : "string slice", StringReason);
    } else if (!isMap && select.Seq.Type.AsSeqType == null) {
      RefuseKind(select);
    } else if (!select.SelectOne && select.E0 == null && select.E1 == null) {
      Refuse(select, "sequence slice", "a slice without bounds is the whole sequence; use the sequence");
    } else {
      VisitAll(new[] { select.Seq, select.E0, select.E1 }.OfType<Expression>());
    }
  }

  private void VisitUpdate(SeqUpdateExpr update) {
    if (update.Seq.Type.AsMapType != null) {
      VisitAll([update.Seq, update.Index, update.Value]);
    } else {
      Refuse(update, "sequence update", "only a map can be updated; build the sequence from slices");
    }
  }

  private void VisitComprehension(ComprehensionExpr comprehension) {
    var isSet = comprehension is SetComprehension;
    var range = CollectionRange.Of(comprehension);
    if (program.CodePoints && range != null && TypeFacts.IsString(range.Source.Type)) {
      Refuse(comprehension, isSet ? "set comprehension" : "quantifier",
        "a string as the range is deferred; write a recursive function over the index");
      return;
    }

    if (range == null || range.IsNarrowed || (!isSet && range.Conditions.Count > 0)) {
      if (isSet) {
        Refuse(comprehension, "set comprehension",
          "only 'set x <- c | P :: f' with one variable over a seq, set or map is compiled");
      } else {
        Refuse(comprehension, "quantifier",
          "only 'forall x <- c :: P' and 'exists x <- c :: P' with one variable over a seq, set or map are compiled");
      }

      return;
    }

    if (TypeFacts.IsString(range.Source.Type)) {
      Refuse(comprehension, "string membership", StringReason);
      return;
    }

    Visit(range.Source);
    var mark = scope.Enter();
    if (types.Check(range.Variable.Type, range.Variable.Origin)) {
      if (!isSet) {
        names.AddClosureParameter(range.Variable);
      }

      scope.Declare(range.Variable);
      VisitConditions(range.Conditions, comprehension.Term);
    }

    scope.Leave(mark);
  }

  // Each condition is reached only when the ones before it hold, and the term when all of them do.
  private void VisitConditions(IReadOnlyList<Expression> conditions, Expression term) {
    if (conditions.Count == 0) {
      Visit(term);
      return;
    }

    Visit(conditions[0]);
    var learned = known.From(conditions[0]);
    RefuseDeadCode(conditions[0], learned.WhenTrue == null);
    known.With(learned.WhenTrue, () => VisitConditions([.. conditions.Skip(1)], term));
  }

  private void VisitLet(LetExpr let, bool statement) {
    if (!let.Exact) {
      Refuse(let, "let-such-that", "its value is whatever satisfies a predicate, and there is no Dart for that");
      return;
    }

    if (!statement) {
      Refuse(let, "let expression",
        "a let is compiled only at the start of a function body, a branch or a match case; move it there or into a function");
      return;
    }

    var mark = scope.Enter();
    foreach (var (pattern, value) in let.LHSs.Zip(let.RHSs)) {
      if (erasure.IsDropped(pattern)) {
        continue;
      }

      if (pattern.Var == null && !IsTupleOfVariables(pattern)) {
        refusals.Add(pattern.Origin, "let pattern", "a let binds a variable or a tuple of variables; use match");
      }

      Visit(value);
      if (pattern.Var is { } bound) {
        known.Bind(bound, value);
      }
    }

    foreach (var pattern in let.LHSs) {
      foreach (var variable in pattern.Vars.Where(v => !v.IsGhost)) {
        CheckType(variable, pattern.Var != null ? FunctionPlace.Open : FunctionPlace.Elsewhere);
        scope.Declare(variable);
      }
    }

    Visit(let.Body, statement: true);
    scope.Leave(mark);
  }

  private static bool IsTupleOfVariables(CasePattern<BoundVar> pattern) =>
    pattern.Ctor?.EnclosingDatatype is TupleTypeDecl && pattern.Arguments!.All(argument => argument.Var != null);

  private void VisitMatch(NestedMatchExpr match, bool statement) {
    Visit(match.Source);
    if (match.Cases.Any(c => HasBareConstructor(c.Pat))) {
      // Neither the coverage nor the bodies mean anything until the pattern is written out.
      match.Cases.ForEach(c => VisitPattern(c.Pat, match.Source.Type));
      return;
    }

    // Dart has patterns for data only, so a function type is refused here.
    if (types.Check(match.Source.Type, match.Source.Origin, FunctionPlace.Elsewhere, isInferred: true)
        && MatchCoverage.Missing(match.Source.Type, match.Cases.Select(c => c.Pat)) is { } missing) {
      Refuse(match, "match", $"no case for {missing}, which Dart cannot know is impossible; write the case out");
    } else if (known.IsNarrow(match.Source) || known.LooksAtKnownField(match)) {
      Refuse(match, "match on a known constructor",
        "Dart knows the constructor here already, so the other cases would be dead code; "
        + "use this match instead of the test in front of it, or match on a new variable, as in var copy := x; match copy");
    } else if (statement && erasure.NeedsStatements(match) && !Datatypes.IsAlwaysExhaustive(match.Source.Type)
        && !MatchCoverage.CoversAllAlone(match.Cases[^1].Pat)) {
      Refuse(match, "match in statement position",
        $"a case has a let, a nested if or a tail call, and Dart does not see that the cases of a switch statement on '{match.Source.Type}' "
        + "cover every value; let the last case cover all that is left, or move the case bodies into functions");
    }

    foreach (var matchCase in match.Cases) {
      var mark = scope.Enter();
      VisitPattern(matchCase.Pat, match.Source.Type);
      known.With(known.FromCase(match.Source, matchCase.Pat), () => Visit(matchCase.Body, statement));
      scope.Leave(mark);
    }
  }

  // Dafny accepts `case Some` for a constructor with fields, and leaves the arguments out of its tree.
  private static bool HasBareConstructor(ExtendedPattern pattern) => pattern switch {
    DisjunctivePattern either => either.Alternatives.Any(HasBareConstructor),
    IdPattern { Ctor: not null, Arguments: null } => true,
    IdPattern { Arguments: { } arguments } => arguments.Any(HasBareConstructor),
    _ => false,
  };

  private void VisitPattern(ExtendedPattern pattern, Type type) {
    switch (pattern) {
      case DisjunctivePattern either:
        either.Alternatives.ForEach(alternative => VisitPattern(alternative, type));
        break;
      case LitPattern literal when TypeFacts.IsBigInt(type):
        refusals.Add(literal.Origin, "literal pattern",
          "Dart has no constant BigInt; compare with if or match on a bounded newtype");
        break;
      case LitPattern literal when TypeFacts.IsReal(type):
        refusals.Add(literal.Origin, "literal pattern", "a Rational is no Dart constant; compare with if");
        break;
      case LitPattern { OptimisticallyDesugaredLit: StringLiteralExpr } literal when program.CodePoints:
        refusals.Add(literal.Origin, "literal pattern",
          "with --code-points a string is a ValueString, which is no Dart constant; compare with if");
        break;
      case LitPattern { OptimisticallyDesugaredLit: CharLiteralExpr } when program.CodePoints:
        break;
      case LitPattern { OptimisticallyDesugaredLit: StringLiteralExpr or { Value: bool or BigInteger } }:
        break;
      case IdPattern { ResolvedLit: not null } constant:
        refusals.Add(constant.Origin, "literal pattern", "a constant as a pattern is deferred; write the literal");
        break;
      case IdPattern { Ctor: { } bare, Arguments: null }:
        refusals.Add(pattern.Origin, "constructor pattern",
          $"it leaves out the arguments of '{bare.Name}'; write {bare.Name}({string.Join(", ", bare.Formals.Select(_ => "_"))})");
        break;
      case IdPattern { Ctor: { } ctor, Arguments: { } arguments }:
        if (type.NormalizeExpand() is UserDefinedType { ResolvedClass: DatatypeDecl datatype } user) {
          var typeArguments = TypeParameter.SubstitutionMap(datatype.TypeArgs, user.TypeArgs);
          foreach (var (field, argument) in ctor.Formals.Zip(arguments)) {
            if (!field.IsGhost) {
              VisitPattern(argument, field.Type.Subst(typeArguments));
            } else if (argument is not IdPattern { Arguments: null, Ctor: null, ResolvedLit: null }) {
              // Dafny accepts this in compiled code, and its own backends then take the wrong case.
              refusals.Add(argument.Origin, "ghost field pattern",
                "the field does not exist when the program runs, so a case cannot depend on it; write _ or a variable");
            }
          }
        }

        break;
      case IdPattern { Arguments: null } binder:
        if (binder.BoundVar is { } variable) {
          scope.Declare(variable);
        }

        break;
      default:
        refusals.Add(pattern.Origin, $"pattern of kind {pattern.GetType().Name}",
          "it is not on the translator's supported list");
        break;
    }
  }
}
