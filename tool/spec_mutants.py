#!/usr/bin/env python3
"""Mutation testing for a Dafny spec: does the proof reject broken versions of the code?

Usage: tool/spec_mutants.py <spec.dfy> [--jobs N] [--out report.json]

The accused is the compiled code, the judge is everything else.

Which declarations are mutated: every `function` and `predicate` that has a body and is not marked
`ghost`, `least`, `greatest` or `twostate`. Only the body between its braces changes. Lemmas, ghost
declarations, datatypes and specification clauses (`requires`, `ensures`, `reads`, `decreases`,
`invariant`) are never touched, and neither is an `assert` inside a body. A non-ghost `method` is
not supported and stops the run.

Operators (each mutant makes one change):
  logic-swap       `&&` <-> `||`, `==>` -> `&&`
  drop-operand     `a && b` -> `a` or `b`; the same for `||`, `==>`, `+`, `-`, `*`
                   (on a recursion such as `[x] + f(s[1..])` this returns the recursive call alone)
  compare-swap     `==` <-> `!=`, `in` <-> `!in`
  compare-bound    `<` <-> `<=`, `>` <-> `>=`
  compare-flip     `<` <-> `>`, `<=` <-> `>=`
  arith-swap       `+` <-> `-`, `*` -> `+` (on sets: union, difference, intersection)
  swap-operands    `a + b` -> `b + a`
  remove-not       `!a` -> `a`
  negate-condition an `if` condition or a comprehension filter `c` -> `!(c)`
  constant         an `if` condition, a filter, or a whole predicate body -> `true` or `false`
  swap-branches    the `then` and `else` results exchanged
  match-arm        the result of one match arm replaced by the result of another arm
  constructor      a datatype constructor replaced by each sibling with the same number of fields
  swap-arguments   two arguments of a call or constructor exchanged
  field            `.f` -> `.g`, where one datatype declares `f` and `g` with the same type
  index            `s[0]` -> `s[|s| - 1]`
  slice            `s[1..]` -> `s[..|s| - 1]` or `s`
  literal          `0` <-> `1`
  drop-update      `m[k := v]` -> `m`
  empty-display    a non-empty `[..]` or `{..}` display -> the empty one

A mutant whose text equals the original, or equals an earlier mutant, is not generated.

Results: REJECTED_BY_PROOF (verification errors), REJECTED_BY_COMPILER (does not parse, resolve or
type-check, which says nothing about the proof), SURVIVED (verifies with 0 errors), TIMED_OUT, and
ERROR (the verifier's output was not understood). A rejection is further marked `theorem` when at
least one error lies in a lemma, and `body-only` when every error lies in compiled or ghost
definitions (termination, index bounds, preconditions, a function's own `ensures`).
"""

import argparse
import concurrent.futures
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# ------------------------------------------------------------------------------------------ lexer

TOKEN = re.compile(
    r"""
    (?P<ws>\s+)
  | (?P<line>//[^\n]*)
  | (?P<block>/\*)
  | (?P<string>@"(?:[^"]|"")*"|"(?:\\.|[^"\\\n])*")
  | (?P<char>'(?:\\u\{[0-9a-fA-F]+\}|\\.|[^'\\\n])')
  | (?P<id>[A-Za-z_?][A-Za-z0-9_'?]*)
  | (?P<num>\d[\d_]*(?:\.\d+)?)
  | (?P<op><==>|==>|<==|!!|!in(?![A-Za-z0-9_'?])|::|:=|:\||:-|==|!=|<=|>=|=>|&&|\|\||\.\.|->|[-+*/%!<>=|&(){}\[\],.;:])
    """,
    re.VERBOSE,
)


class Token:
    def __init__(self, kind, text, start):
        self.kind, self.text, self.start = kind, text, start
        self.end = start + len(text)


def lex(source):
    tokens, at = [], 0
    while at < len(source):
        match = TOKEN.match(source, at)
        if not match:
            raise SystemExit(f"cannot read the source at offset {at}: {source[at:at + 30]!r}")
        kind = match.lastgroup
        if kind == "block":  # block comments nest
            depth, at = 1, match.end()
            while depth:
                step = re.compile(r"/\*|\*/").search(source, at)
                if not step:
                    raise SystemExit("unterminated comment")
                depth += 1 if step.group() == "/*" else -1
                at = step.end()
            continue
        if kind not in ("ws", "line"):
            tokens.append(Token(kind, match.group(), at))
        at = match.end()
    tokens.append(Token("eof", "", len(source)))
    return tokens


# ----------------------------------------------------------------------------------- declarations

DECL_WORDS = {"function", "predicate", "method", "lemma", "datatype", "const", "class", "trait",
              "newtype", "type", "module", "import", "export", "iterator", "constructor"}
MODIFIERS = {"ghost", "least", "greatest", "twostate", "static", "opaque"}
OPEN, CLOSE = {"(": ")", "[": "]", "{": "}"}, {")", "]", "}"}


def closing(tokens, i):
    """The index of the bracket that closes tokens[i]."""
    depth = 0
    while True:
        text = tokens[i].text
        if text in OPEN:
            depth += 1
        elif text in CLOSE:
            depth -= 1
            if depth == 0:
                return i
        if tokens[i].kind == "eof":
            raise SystemExit("unbalanced brackets")
        i += 1


class Decl:
    def __init__(self, kind, name, ghost, first, start):
        self.kind, self.name, self.ghost, self.first, self.start = kind, name, ghost, first, start
        self.body = None  # (index of "{", index of "}")
        self.last = first


def body_open(tokens, i):
    """The body brace of the function or lemma whose keyword is before tokens[i], or None.

    A `{` opens the body when the token before it can end a signature or an expression. A set
    display such as `{}` or `{x}` follows an operator, a comma, `(` or a clause keyword.
    """
    depth = 0
    clause_words = {"requires", "ensures", "decreases", "reads", "modifies", "invariant"}
    while tokens[i].kind != "eof":
        text = tokens[i].text
        if text == "{" and depth == 0:
            before = tokens[i - 1]
            ends = before.text in (")", "]", "}", ">") or (
                before.kind in ("id", "num", "string", "char") and before.text not in clause_words)
            if ends:
                return i
            i = closing(tokens, i) + 1
            continue
        if text in ("(", "["):
            depth += 1
        elif text in (")", "]"):
            depth -= 1
        elif depth == 0 and (text in DECL_WORDS or text in MODIFIERS):
            return None
        i += 1
    return None


def declarations(tokens):
    decls, i = [], 0
    while tokens[i].kind != "eof":
        word = tokens[i].text
        if word == "export":  # skip its clause lists
            i += 1
            while tokens[i].text not in DECL_WORDS and tokens[i].kind != "eof":
                i += 1
            continue
        if word not in DECL_WORDS or word == "module":
            i += 1
            continue
        first = i
        while first > 0 and tokens[first - 1].text in MODIFIERS:
            first -= 1
        ghost = word == "lemma" or any(tokens[k].text in ("ghost", "least", "greatest", "twostate")
                                       for k in range(first, i))
        at = i + 1
        while tokens[at].text == "{":  # attributes stand before the name
            at = closing(tokens, at) + 1
        decl = Decl(word, tokens[at].text, ghost, first, tokens[first].start)
        if word in ("function", "predicate", "lemma", "method"):
            brace = body_open(tokens, at + 1)
            if brace is not None:
                decl.body = (brace, closing(tokens, brace))
                decl.last = decl.body[1]
                i = decl.last + 1
                decls.append(decl)
                continue
        decls.append(decl)
        i += 1
    for k, decl in enumerate(decls):  # where each declaration ends
        if decl.body is None:
            nxt = decls[k + 1].first if k + 1 < len(decls) else len(tokens) - 1
            decl.last = nxt - 1
    return decls


def datatypes(tokens, decls):
    """name -> {constructor -> [(field, type text)]}"""
    result = {}
    for decl in decls:
        if decl.kind != "datatype":
            continue
        i = decl.first
        while tokens[i].text != "=":
            i += 1
        i += 1
        constructors = {}
        if tokens[i].text == "|":
            i += 1
        while i <= decl.last and tokens[i].kind == "id":
            name, fields = tokens[i].text, []
            i += 1
            if tokens[i].text == "(":
                end, k, depth, part = closing(tokens, i), i + 1, 0, []
                while k <= end:
                    text = tokens[k].text
                    if (text == "," and depth == 0) or k == end:
                        if part:
                            words = [t.text for t in part]
                            colon = words.index(":") if ":" in words else -1
                            fields.append((words[colon - 1] if colon > 0 else None,
                                           "".join(words[colon + 1:])))
                        part = []
                    else:
                        depth += (text in ("<", "(")) - (text in (">", ")"))
                        part.append(tokens[k])
                    k += 1
                i = end + 1
            constructors[name] = fields
            if tokens[i].text != "|":
                break
            i += 1
        result[decl.name] = constructors
    return result


# ------------------------------------------------------------------------------ expression parser


class Node:
    def __init__(self, kind, start, end, children=(), **extra):
        self.kind, self.start, self.end, self.children = kind, start, end, list(children)
        self.__dict__.update(extra)


class Parser:
    """The expression subset that function bodies use. Anything else stops the run."""

    BINARY = [["<==>"], ["==>"], ["||"], ["&&"],
              ["==", "!=", "<", "<=", ">", ">=", "in", "!in", "!!"], ["+", "-"], ["*", "/", "%"]]

    def __init__(self, tokens, source):
        self.tokens, self.source, self.i = tokens, source, 0

    def peek(self, ahead=0):
        return self.tokens[self.i + ahead].text

    def take(self, expected=None):
        token = self.tokens[self.i]
        if expected is not None and token.text != expected:
            line = self.source.count("\n", 0, token.start) + 1
            raise SystemExit(f"line {line}: expected {expected!r}, found {token.text!r}")
        self.i += 1
        return token

    def skip_type(self):
        self.take()
        if self.peek() == "<":
            depth = 0
            while True:
                text = self.take().text
                depth += (text == "<") - (text == ">")
                if depth == 0:
                    break

    def expression(self):
        start = self.tokens[self.i].start
        word = self.peek()
        if word == "if":
            self.take()
            condition = self.expression()
            self.take("then")
            yes = self.expression()
            self.take("else")
            no = self.expression()
            return Node("if", start, no.end, [condition, yes, no])
        if word == "match":
            self.take()
            subject = self.expression()
            braced = self.peek() == "{"
            if braced:
                self.take()
            arms = []
            while self.peek() == "case":
                self.take()
                depth = 0
                while depth or self.peek() != "=>":
                    text = self.take().text
                    depth += (text == "(") - (text == ")")
                self.take("=>")
                arms.append(self.expression())
            end = self.take("}").end if braced else arms[-1].end
            return Node("match", start, end, [subject] + arms, arms=arms)
        if word == "var":
            self.take()
            self.take()
            if self.peek() == ":":
                self.take()
                self.skip_type()
            self.take(":=")
            value = self.expression()
            self.take(";")
            rest = self.expression()
            return Node("let", start, rest.end, [value, rest])
        if word == "assert":
            while self.take().text != ";":
                pass
            return self.expression()
        if word in ("set", "forall", "exists", "iset", "map", "imap") and self.tokens[self.i + 1].kind == "id":
            return self.comprehension()
        return self.binary(0)

    def comprehension(self):
        start = self.take().start
        domains, condition, term = [], None, None
        while True:
            self.take()  # variable
            if self.peek() == ":":
                self.take()
                self.skip_type()
            if self.peek() == "<-":  # not lexed as one token
                pass
            if self.peek() == "<" and self.peek(1) == "-":
                self.take()
                self.take()
                domains.append(self.binary(0))
            if self.peek() != ",":
                break
            self.take()
        if self.peek() == "|":
            self.take()
            condition = self.expression()
        if self.peek() == "::":
            self.take()
            term = self.expression()
        parts = domains + [p for p in (condition, term) if p]
        return Node("comprehension", start, parts[-1].end, parts, filter=condition)

    def binary(self, level):
        if level == len(self.BINARY):
            return self.unary()
        left = self.binary(level + 1)
        while self.peek() in self.BINARY[level]:
            op = self.take()
            if self.peek() in ("if", "match", "var", "forall", "exists"):
                right = self.expression()
            else:
                right = self.binary(level + 1)
            left = Node("binary", left.start, right.end, [left, right], op=op)
        return left

    def unary(self):
        if self.peek() in ("!", "-"):
            op = self.take()
            inner = self.unary()
            return Node("unary", op.start, inner.end, [inner], op=op)
        return self.postfix()

    def arguments(self, closer):
        items = []
        while self.peek() != closer:
            items.append(self.expression())
            if self.peek() == ",":
                self.take()
        return items, self.take(closer).end

    def postfix(self):
        node = self.primary()
        while True:
            word = self.peek()
            if word == ".":
                self.take()
                name = self.take()
                node = Node("member", node.start, name.end, [node], name=name)
            elif word == "(":
                self.take()
                items, end = self.arguments(")")
                node = Node("call", node.start, end, [node] + items, args=items)
            elif word == "[":
                self.take()
                low = None if self.peek() == ".." else self.expression()
                if self.peek() == ":=":
                    self.take()
                    value = self.expression()
                    end = self.take("]").end
                    node = Node("update", node.start, end, [node, low, value])
                elif self.peek() == "..":
                    self.take()
                    high = None if self.peek() == "]" else self.expression()
                    end = self.take("]").end
                    node = Node("slice", node.start, end, [n for n in (node, low, high) if n],
                                target=node, low=low, high=high)
                else:
                    end = self.take("]").end
                    node = Node("index", node.start, end, [node, low], target=node, index=low)
            else:
                return node

    def primary(self):
        token = self.tokens[self.i]
        text = token.text
        if text == "(":
            self.take()
            inner = self.expression()
            end = self.take(")").end
            return Node("paren", token.start, end, [inner])
        if text in ("[", "{"):
            self.take()
            items, end = self.arguments("]" if text == "[" else "}")
            return Node("display", token.start, end, items, opener=text)
        if text == "|":
            self.take()
            inner = self.expression()
            end = self.take("|").end
            return Node("size", token.start, end, [inner])
        if text == "map" and self.peek(1) == "[":
            self.take()
            self.take()
            items, end = [], None
            while self.peek() != "]":
                items.append(self.expression())
                self.take(":=")
                items.append(self.expression())
                if self.peek() == ",":
                    self.take()
            end = self.take("]").end
            return Node("mapdisplay", token.start, end, items)
        if token.kind in ("id", "num", "string", "char"):
            self.take()
            return Node("atom", token.start, token.end, token=token)
        line = self.source.count("\n", 0, token.start) + 1
        raise SystemExit(f"line {line}: unsupported expression starting with {text!r}")


# -------------------------------------------------------------------------------------- operators


class Mutator:
    def __init__(self, source, types):
        self.source = source
        self.constructors = {}  # name -> (datatype, arity)
        for datatype, table in types.items():
            for name, fields in table.items():
                self.constructors[name] = (datatype, len(fields))
        self.types = types
        self.siblings = {}  # field -> fields of the same type in the same datatype
        for table in types.values():
            fields = [f for group in table.values() for f in group if f[0]]
            for name, kind in fields:
                for other, other_kind in fields:
                    if other != name and other_kind == kind:
                        self.siblings.setdefault(name, []).append(other)
        self.found = []

    def text(self, node):
        return self.source[node.start:node.end]

    def add(self, operator, start, end, replacement, decl):
        self.found.append((start, end, replacement, operator, decl))

    def condition(self, node, decl):
        text = self.text(node)
        self.add("negate-condition", node.start, node.end, f"!({text})", decl)
        for value in ("true", "false"):
            self.add("constant", node.start, node.end, value, decl)

    def visit(self, node, decl):
        kind = node.kind
        if kind == "binary":
            left, right = node.children
            op = node.op
            table = {
                "&&": [("logic-swap", "||")], "||": [("logic-swap", "&&")],
                "==>": [("logic-swap", "&&")],
                "==": [("compare-swap", "!=")], "!=": [("compare-swap", "==")],
                "in": [("compare-swap", "!in")], "!in": [("compare-swap", "in")],
                "<": [("compare-bound", "<="), ("compare-flip", ">")],
                "<=": [("compare-bound", "<"), ("compare-flip", ">=")],
                ">": [("compare-bound", ">="), ("compare-flip", "<")],
                ">=": [("compare-bound", ">"), ("compare-flip", "<=")],
                "+": [("arith-swap", "-")], "-": [("arith-swap", "+")], "*": [("arith-swap", "+")],
            }
            for operator, new in table.get(op.text, []):
                self.add(operator, op.start, op.end, new, decl)
            if op.text in ("&&", "||", "==>", "+", "-", "*"):
                self.add("drop-operand", node.start, node.end, self.text(left), decl)
                self.add("drop-operand", node.start, node.end, self.text(right), decl)
            if op.text == "+":
                between = self.source[left.end:right.start]
                self.add("swap-operands", node.start, node.end,
                         self.text(right) + between + self.text(left), decl)
        elif kind == "unary" and node.op.text == "!":
            self.add("remove-not", node.start, node.end, self.text(node.children[0]), decl)
        elif kind == "if":
            condition, yes, no = node.children
            self.condition(condition, decl)
            middle = self.source[yes.end:no.start]
            self.add("swap-branches", yes.start, no.end,
                     self.text(no) + middle + self.text(yes), decl)
        elif kind == "comprehension" and node.filter:
            self.condition(node.filter, decl)
        elif kind == "match":
            for arm in node.arms:
                for other in node.arms:
                    if other is not arm:
                        self.add("match-arm", arm.start, arm.end, self.wrapped(other), decl)
        elif kind == "call":
            args = node.args
            for i in range(len(args)):
                for j in range(i + 1, len(args)):
                    pieces = [self.text(a) for a in args]
                    pieces[i], pieces[j] = pieces[j], pieces[i]
                    self.add("swap-arguments", args[0].start, args[-1].end, ", ".join(pieces), decl)
        elif kind == "atom" and node.token.kind == "id" and node.token.text in self.constructors:
            datatype, arity = self.constructors[node.token.text]
            for name, fields in self.types[datatype].items():
                if name != node.token.text and len(fields) == arity:
                    self.add("constructor", node.start, node.end, name, decl)
        elif kind == "atom" and node.token.text in ("0", "1"):
            self.add("literal", node.start, node.end, "1" if node.token.text == "0" else "0", decl)
        elif kind == "member":
            for other in self.siblings.get(node.name.text, []):
                self.add("field", node.name.start, node.name.end, other, decl)
        elif kind == "index" and self.text(node.index) == "0":
            target = self.text(node.target)
            self.add("index", node.index.start, node.index.end, f"|{target}| - 1", decl)
        elif kind == "slice" and node.low and self.text(node.low) == "1" and not node.high:
            target = self.text(node.target)
            self.add("slice", node.start, node.end, f"{target}[..|{target}| - 1]", decl)
            self.add("slice", node.start, node.end, target, decl)
        elif kind == "update":
            self.add("drop-update", node.start, node.end, self.text(node.children[0]), decl)
        elif kind == "display" and node.children:
            empty = "[]" if node.opener == "[" else "{}"
            self.add("empty-display", node.start, node.end, empty, decl)
        for child in node.children:
            self.visit(child, decl)

    def wrapped(self, node):
        """An arm's text, parenthesised so that a nested match cannot swallow later arms."""
        text = self.text(node)
        return f"({text})" if node.kind in ("match", "let", "if") else text


def generate(source, tokens, decls, types):
    mutator = Mutator(source, types)
    for decl in decls:
        if decl.ghost or decl.kind not in ("function", "predicate", "method") or not decl.body:
            continue
        if decl.kind == "method":
            raise SystemExit(f"a compiled method is not supported: {decl.name}")
        opening, close = decl.body
        inner = tokens[opening + 1:close] + [Token("eof", "", tokens[close].start)]
        parser = Parser(inner, source)
        root = parser.expression()
        if parser.tokens[parser.i].kind != "eof":
            raise SystemExit(f"{decl.name}: the body was not read to its end")
        if decl.kind == "predicate":
            for value in ("true", "false"):
                mutator.add("constant", root.start, root.end, value, decl.name)
        mutator.visit(root, decl.name)

    seen, mutants = set(), []
    for start, end, new, operator, decl in sorted(mutator.found, key=lambda m: (m[0], m[1], m[3], m[2])):
        mutated = source[:start] + new + source[end:]
        squeezed = " ".join(mutated.split())
        if squeezed == " ".join(source.split()) or squeezed in seen:
            continue
        seen.add(squeezed)
        mutants.append({
            "id": len(mutants) + 1, "operator": operator, "declaration": decl,
            "line": source.count("\n", 0, start) + 1,
            "column": start - source.rfind("\n", 0, start),
            "original": source[start:end], "replacement": new, "source": mutated,
        })
    return mutants


# --------------------------------------------------------------------------- what theorems mention


def mentions(tokens, source, decls):
    """For each compiled function: is it named by the specification, directly or through code?"""
    by_name = {d.name: d for d in decls if d.kind in ("function", "predicate", "lemma")}
    compiled = {n for n, d in by_name.items() if not d.ghost}

    def names(first, last):
        return {tokens[k].text for k in range(first, last + 1) if tokens[k].text in by_name}

    # Start from lemma statements (signature and clauses, not proofs), then open ghost definitions.
    todo, direct = [], set()
    for decl in decls:
        if decl.kind == "lemma":
            end = decl.body[0] - 1 if decl.body else decl.last
            todo += names(decl.first + 2, end)
    seen = set()
    while todo:
        name = todo.pop()
        if name in seen:
            continue
        seen.add(name)
        decl = by_name[name]
        if name in compiled:
            direct.add(name)
        elif decl.kind != "lemma":
            todo += names(decl.first + 2, decl.last)
    reached, todo = set(direct), list(direct)
    while todo:
        decl = by_name[todo.pop()]
        for name in names(decl.first + 2, decl.last) & compiled:
            if name not in reached:
                reached.add(name)
                todo.append(name)
    return {n: ("named" if n in direct else "through-code" if n in reached else "none")
            for n in compiled}


# -------------------------------------------------------------------------------------- verifying

SUMMARY = re.compile(r"Dafny program verifier finished with (\d+) verified, (\d+) errors?(.*)")
ERROR_AT = re.compile(r"^.*\.dfy\((\d+),(\d+)\): Error:? ?(.*)$", re.MULTILINE)


def verify(path, time_limit, wall_limit):
    command = ["bash", "-c", '. "$1/tool/env.sh"; shift; exec dafny verify "$@"', "spec_mutants",
               ROOT, path, "--enforce-determinism", "--cores", "2",
               "--verification-time-limit", str(time_limit)]
    began = time.monotonic()
    process = subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                               text=True, start_new_session=True)
    try:
        output, _ = process.communicate(timeout=wall_limit)
    except subprocess.TimeoutExpired:
        os.killpg(process.pid, signal.SIGKILL)  # only the group this run started
        output, _ = process.communicate()
        return "TIMED_OUT", output, time.monotonic() - began
    seconds = time.monotonic() - began
    summary = SUMMARY.search(output)
    if summary:
        errors, rest = int(summary.group(2)), summary.group(3)
        if errors:
            return "REJECTED_BY_PROOF", output, seconds
        if "time out" in rest or "out of resource" in rest:
            return "TIMED_OUT", output, seconds
        if process.returncode == 0:
            return "SURVIVED", output, seconds
        return "ERROR", output, seconds
    if re.search(r"(resolution|type|parse) errors? detected", output):
        return "REJECTED_BY_COMPILER", output, seconds
    return "ERROR", output, seconds


def line_owner(source, tokens, decls, line):
    offset = sum(len(t) + 1 for t in source.split("\n")[:line - 1])
    end_of_line = source.find("\n", offset)
    owner = None
    for decl in decls:
        if decl.start <= (end_of_line if end_of_line >= 0 else len(source)):
            owner = decl
    return owner


def main():
    arguments = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    arguments.add_argument("spec")
    arguments.add_argument("--jobs", type=int, default=max(1, (os.cpu_count() or 2) // 4))
    arguments.add_argument("--out", help="write the JSON report here")
    arguments.add_argument("--time-limit", type=int, default=60,
                           help="seconds for each assertion batch (dafny)")
    arguments.add_argument("--wall-limit", type=int, default=600, help="seconds for each mutant")
    arguments.add_argument("--list", action="store_true", help="print the mutants and stop")
    options = arguments.parse_args()

    with open(options.spec, encoding="utf-8") as handle:
        source = handle.read()
    tokens = lex(source)
    if any(t.text == "include" for t in tokens):
        raise SystemExit("include directives are not supported: the mutants are single-file copies")
    decls = declarations(tokens)
    types = datatypes(tokens, decls)
    mutants = generate(source, tokens, decls, types)
    pinned = mentions(tokens, source, decls)
    mutated = sorted({m["declaration"] for m in mutants},
                     key=[d.name for d in decls].index)
    compiled = [d.name for d in decls
                if not d.ghost and d.kind in ("function", "predicate") and d.body]

    print(f"{options.spec}")
    print(f"compiled functions and predicates: {len(compiled)}; with mutants: {len(mutated)}")
    for name in compiled:
        count = sum(m["declaration"] == name for m in mutants)
        print(f"  {name}: {count} mutants, named by theorems: {pinned[name]}")
    skipped = [d.name for d in decls if d.ghost and d.kind != "lemma"]
    print(f"left alone: {len(skipped)} ghost declarations ({', '.join(skipped)}), "
          f"{sum(d.kind == 'lemma' for d in decls)} lemmas")
    print(f"mutants: {len(mutants)}")
    if options.list:
        for m in mutants:
            print(f"#{m['id']} {m['line']}:{m['column']} {m['declaration']} {m['operator']}: "
                  f"{m['original']!r} -> {m['replacement']!r}")
        return 0

    work = os.path.join(ROOT, ".tools", "scratch", "spec-mutants", f"run-{os.getpid()}")
    name = os.path.basename(options.spec)

    def write(label, text):
        directory = os.path.join(work, label)
        os.makedirs(directory, exist_ok=True)
        path = os.path.join(directory, name)
        with open(path, "w", encoding="utf-8") as handle:
            handle.write(text)
        return path

    status, output, seconds = verify(write("baseline", source), options.time_limit, options.wall_limit)
    baseline = SUMMARY.search(output)
    if status != "SURVIVED":
        raise SystemExit(f"the unchanged spec does not verify ({status}):\n{output}")
    print(f"baseline: {baseline.group(0)} ({seconds:.0f} s)", flush=True)

    def run(mutant):
        status, output, seconds = verify(write(str(mutant["id"]), mutant["source"]),
                                         options.time_limit, options.wall_limit)
        result = {k: v for k, v in mutant.items() if k != "source"}
        result.update(status=status, seconds=round(seconds, 1),
                      namedByTheorems=pinned[mutant["declaration"]])
        if status != "SURVIVED":
            mutated_source = mutant["source"]
            mutated_tokens = lex(mutated_source)
            mutated_decls = declarations(mutated_tokens)
            errors = []
            for found in ERROR_AT.finditer(output):
                line = int(found.group(1))
                owner = line_owner(mutated_source, mutated_tokens, mutated_decls, line)
                errors.append({"line": line, "message": found.group(3),
                               "in": owner.name if owner else None,
                               "kind": owner.kind if owner else None})
            result["errors"] = errors
            if status == "REJECTED_BY_PROOF":
                result["rejectedBy"] = ("theorem" if any(e["kind"] == "lemma" for e in errors)
                                        else "body-only")
            if status == "ERROR":
                result["output"] = output[-3000:]
        return result

    results = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=options.jobs) as pool:
        futures = [pool.submit(run, m) for m in mutants]
        for done, future in enumerate(concurrent.futures.as_completed(futures), 1):
            result = future.result()
            results.append(result)
            print(f"[{done}/{len(mutants)}] #{result['id']} line {result['line']} "
                  f"{result['operator']}: {result['status']} ({result['seconds']} s)", flush=True)
    results.sort(key=lambda r: r["id"])
    shutil.rmtree(work, ignore_errors=True)

    def count(status):
        return sum(r["status"] == status for r in results)

    resolved = len(results) - count("REJECTED_BY_COMPILER") - count("ERROR")
    rejected = count("REJECTED_BY_PROOF")
    summary = {
        "declarationsMutated": len(mutated),
        "generated": len(results),
        "rejectedByProof": rejected,
        "rejectedByTheorem": sum(r.get("rejectedBy") == "theorem" for r in results),
        "rejectedByBodyOnly": sum(r.get("rejectedBy") == "body-only" for r in results),
        "rejectedByCompiler": count("REJECTED_BY_COMPILER"),
        "survived": count("SURVIVED"),
        "timedOut": count("TIMED_OUT"),
        "errors": count("ERROR"),
        "resolved": resolved,
        "killRate": round(rejected / resolved, 4) if resolved else None,
    }
    print("\nsummary")
    for key, value in summary.items():
        print(f"  {key}: {value}")
    print("survivors")
    for r in results:
        if r["status"] == "SURVIVED":
            print(f"  #{r['id']} line {r['line']} {r['declaration']} {r['operator']}: "
                  f"{r['original']!r} -> {r['replacement']!r}")
    if options.out:
        report = {"spec": options.spec, "baseline": baseline.group(0), "summary": summary,
                  "declarations": {n: {"namedByTheorems": pinned[n],
                                       "mutants": sum(r["declaration"] == n for r in results)}
                                   for n in compiled},
                  "mutants": results}
        with open(options.out, "w", encoding="utf-8") as handle:
            json.dump(report, handle, indent=2)
            handle.write("\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
