from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from calculator_engine import CalculationError, calculate


class CalculatorEngineTest(unittest.TestCase):
    def test_basic_operations_with_precedence(self) -> None:
        self.assertEqual(calculate("2+3*4"), "14")

    def test_parentheses(self) -> None:
        self.assertEqual(calculate("(2+3)*4"), "20")

    def test_decimal_division(self) -> None:
        self.assertEqual(calculate("7/2"), "3.5")

    def test_percent(self) -> None:
        self.assertEqual(calculate("200x10%"), "20")

    def test_unicode_operator_aliases(self) -> None:
        self.assertEqual(calculate("6\u00d77\u00f72"), "21")

    def test_rejects_unsupported_characters(self) -> None:
        with self.assertRaises(CalculationError):
            calculate("__import__('os').system('dir')")

    def test_division_by_zero(self) -> None:
        with self.assertRaisesRegex(CalculationError, "nol"):
            calculate("8/0")


if __name__ == "__main__":
    unittest.main()
