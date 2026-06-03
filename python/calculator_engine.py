from __future__ import annotations

import ast
import operator
import re
from collections.abc import Callable
from decimal import Decimal, DivisionByZero, InvalidOperation, getcontext

getcontext().prec = 28

_ALLOWED_CHARACTERS = re.compile(r"^[0-9+\-*/().%\s]+$")
_PERCENT_VALUE = re.compile(r"(?P<number>(?:\d+(?:\.\d*)?|\.\d+))%")


class CalculationError(ValueError):
    """Raised when an expression cannot be calculated safely."""


def calculate(expression: str) -> str:
    normalized = _normalize_expression(expression)

    try:
        tree = ast.parse(normalized, mode="eval")
        value = _evaluate(tree)
    except (SyntaxError, ValueError, TypeError, ZeroDivisionError, InvalidOperation, DivisionByZero) as exc:
        if isinstance(exc, CalculationError):
            raise
        raise CalculationError("Ekspresi tidak valid") from exc

    return _format_decimal(value)


def _normalize_expression(expression: str) -> str:
    if not expression or not expression.strip():
        raise CalculationError("Ekspresi kosong")

    normalized = (
        expression.replace("x", "*")
        .replace("X", "*")
        .replace("\u00d7", "*")
        .replace("\u00f7", "/")
        .replace(",", ".")
        .strip()
    )

    if not _ALLOWED_CHARACTERS.fullmatch(normalized):
        raise CalculationError("Ekspresi memuat karakter yang tidak didukung")

    while "%" in normalized:
        updated = _PERCENT_VALUE.sub(r"(\g<number>/100)", normalized)
        if updated == normalized:
            raise CalculationError("Persen harus mengikuti angka")
        normalized = updated

    return normalized


def _evaluate(node: ast.AST) -> Decimal:
    if isinstance(node, ast.Expression):
        return _evaluate(node.body)

    if isinstance(node, ast.Constant) and isinstance(node.value, (int, float)):
        return Decimal(str(node.value))

    if isinstance(node, ast.UnaryOp):
        operand = _evaluate(node.operand)
        if isinstance(node.op, ast.UAdd):
            return operand
        if isinstance(node.op, ast.USub):
            return -operand

    if isinstance(node, ast.BinOp):
        left = _evaluate(node.left)
        right = _evaluate(node.right)
        return _apply_operator(node.op, left, right)

    raise CalculationError("Ekspresi tidak didukung")


def _apply_operator(operator_node: ast.operator, left: Decimal, right: Decimal) -> Decimal:
    operations: dict[type[ast.operator], Callable[[Decimal, Decimal], Decimal]] = {
        ast.Add: operator.add,
        ast.Sub: operator.sub,
        ast.Mult: operator.mul,
    }

    if isinstance(operator_node, ast.Div):
        if right == 0:
            raise CalculationError("Tidak bisa membagi dengan nol")
        return left / right

    operation = operations.get(type(operator_node))
    if operation is None:
        raise CalculationError("Operator tidak didukung")

    return operation(left, right)


def _format_decimal(value: Decimal) -> str:
    if not value.is_finite():
        raise CalculationError("Hasil tidak valid")

    if value == value.to_integral_value():
        return str(value.quantize(Decimal(1)))

    return f"{value:.12g}"


if __name__ == "__main__":
    import sys

    print(calculate(" ".join(sys.argv[1:])))
