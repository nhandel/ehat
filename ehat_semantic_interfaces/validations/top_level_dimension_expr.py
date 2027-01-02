"""Checks the SQL of a top-level dimension, which can only use the values of its inputs."""

from __future__ import annotations

import logging
import re
from typing import Iterable, List, Optional, Sequence, Tuple

import sqlglot
from sqlglot import exp
from sqlglot.errors import SqlglotError
from sqlglot.tokens import Token, Tokenizer

logger = logging.getLogger(__name__)

# The expression only has to be valid in one of these, as a manifest doesn't say which warehouse it's for. `None` is the general
# one of SQLGlot.
_DIALECTS = (None, "bigquery", "clickhouse", "databricks", "duckdb", "postgres", "redshift", "snowflake")

# A word of SQL, e.g. `status`, `CASE` or `IS`.
_WORD = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")
# These can't be the name of a column without quotes, so they don't need to be an input.
_KEYWORDS = frozenset(
    "AND BETWEEN CASE ELSE END ESCAPE FALSE ILIKE IN IS LIKE NOT NULL OR REGEXP RLIKE THEN TRUE WHEN".split()
)
_OPERATORS = frozenset("( ) [ ] , + - * / % = == <> != < <= > >= || ~ ::".split())
_CAST_FUNCTIONS = frozenset(("CAST", "TRY_CAST", "SAFE_CAST"))
# At least one of the warehouses reads these names as a function. e.g. `user` is the user of the database in PostgreSQL.
_FUNCTION_WITHOUT_PARENTHESES = re.compile(
    r"current_\w+|(session_|system_)?user|localtime(stamp)?|sysdate|systimestamp"
)

_INVALID_SQL = "It isn't valid SQL for one value."
_HAS_SUBQUERY = (
    "It can't have a subquery. To use the rows of another table, define a dimension with an `aggregation` in its semantic model, "
    "and list that in `dimensions`."
)


def find_expr_problem(expr: str, input_names: Sequence[str]) -> Optional[str]:
    """Return why the SQL can't be used with these inputs, or None if it can.

    e.g. with the inputs `is_gift` and `status`, `LEFT(priority, 1)` has a problem, as `priority` isn't one of them. This doesn't
    know all functions and types of the warehouses. If it's not clear whether a word is a column, it's a problem.
    """
    if "{{" in expr or "{%" in expr:
        return "It can't have a template. List the name in `dimensions`, and write only the name, e.g. `status`."
    if "\\'" in expr:
        return "It can't have `\\'`, as warehouses read that in different ways. Write `''` for a quote in a text."
    try:
        tokens = Tokenizer().tokenize(expr)
    except SqlglotError:
        return _INVALID_SQL
    if any(token.comments for token in tokens):
        return "It can't have a comment. Use the `description` of the dimension instead."
    # `EXISTS(order__tags WHERE ...)` is only for filters. It isn't SQL, so it can't be parsed.
    if any(_is_word(token) and token.text.upper() == "EXISTS" for token in tokens):
        return _HAS_SUBQUERY
    # Parsed first, as this knows e.g. that `status` in `(SELECT status FROM orders)` isn't the problem.
    return _find_problem_with_structure(expr) or _find_problem_with_words(tokens, input_names)


def find_unused_names(expr: str, input_names: Sequence[str]) -> Sequence[str]:
    """Return the inputs that aren't in valid SQL. e.g. a text such as 'status' isn't the input."""
    used_words = {token.text for token in Tokenizer().tokenize(expr) if _is_word(token)}
    return tuple(input_name for input_name in input_names if input_name not in used_words)


def is_name_of_function(name: str) -> bool:
    """Return whether a warehouse reads the name without parentheses as a function, and not as a column."""
    return _FUNCTION_WITHOUT_PARENTHESES.fullmatch(name) is not None


def _parse_in_each_dialect(expr: str) -> Iterable[exp.Expression]:
    for dialect in _DIALECTS:
        try:
            # With the `SELECT`, a name such as `comment` at the start isn't read as a command.
            statements = sqlglot.parse(f"SELECT {expr}", dialect=dialect)
        except SqlglotError:
            continue
        # e.g. there are more than one for `status; DROP TABLE orders`, and two values for `is_gift, status`.
        if len(statements) == 1 and statements[0] is not None and len(statements[0].expressions) == 1:
            yield statements[0].expressions[0]


def _find_problem_with_structure(expr: str) -> Optional[str]:
    parsed_exprs: List[exp.Expression] = [
        # An alias is for `status kind`, where the `SELECT` allows more than the expression does.
        parsed_expr
        for parsed_expr in _parse_in_each_dialect(expr)
        if parsed_expr.key != "alias"
    ]
    if len(parsed_exprs) == 0:
        return _INVALID_SQL
    for parsed_expr in parsed_exprs:
        if parsed_expr.find(exp.Select, exp.Subquery) is not None:
            return _HAS_SUBQUERY
        if parsed_expr.find(exp.Window) is not None:
            return "It can't have a window function, as it's calculated from the values of one entity."
        if parsed_expr.find(exp.AggFunc, exp.Star) is not None:
            return (
                "It can't have an aggregation, as it's calculated from the values of one entity. Use a metric, or a dimension "
                "with an `aggregation` in the semantic model that has the rows."
            )
    return None


def _is_word(token: Token) -> bool:
    return token.token_type.name not in ("STRING", "IDENTIFIER") and _WORD.fullmatch(token.text) is not None


def _find_problem_with_words(tokens: Sequence[Token], input_names: Sequence[str]) -> Optional[str]:
    names = ", ".join(f"`{input_name}`" for input_name in input_names)
    # For each open parenthesis, the word before it, and whether it's in a type. e.g. `("CAST", False)` in `CAST(status AS text)`.
    open_parentheses: List[Tuple[str, bool]] = []
    is_type = False
    for i, token in enumerate(tokens):
        text = token.text
        previous_text = tokens[i - 1].text.upper() if i > 0 else ""
        next_text = tokens[i + 1].text if i + 1 < len(tokens) else ""
        token_type = token.token_type.name

        if token_type in ("STRING", "NUMBER"):
            continue
        if token_type == "IDENTIFIER":
            return f'It can\'t have a name in quotes, such as `"{text}"`. Write a name without them, and a text in single quotes.'
        if "." in (text, next_text):
            return f"It can't have a name with a `.`, such as the name of a table. Write only the name of an input: {names}."

        if text == "(":
            open_parentheses.append((previous_text, is_type))
            continue
        if text == ")" and open_parentheses:
            _, is_type = open_parentheses.pop()
            continue
        # After `AS`, the rest in the parentheses of a `CAST` is the type. After `::`, that's the next word.
        if text.upper() == "AS" and open_parentheses and open_parentheses[-1][0] in _CAST_FUNCTIONS:
            is_type = True
            continue
        if is_type or previous_text == "::":
            continue

        words = text.upper().split()
        if text in input_names and next_text != "(":
            continue
        # `IS DISTINCT FROM` is the only use of these two. The tokenizer can return more than one word, e.g. `SIMILAR TO`.
        if words == ["DISTINCT"] and previous_text in ("IS", "NOT"):
            continue
        if words == ["FROM"] and previous_text == "DISTINCT":
            continue
        if words == ["SIMILAR", "TO"] or text in _OPERATORS or all(word in _KEYWORDS for word in words):
            continue
        # The name of a function, which doesn't have to be known.
        if _is_word(token) and next_text == "(":
            continue
        if _is_word(token):
            return f"`{text}` isn't one of its `dimensions`: {names}. If it's a dimension of the entity, add it there."
        return f"It can't have `{text}`."
    return None
