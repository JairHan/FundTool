import datetime as dt
import sys
import unittest
from pathlib import Path
from zoneinfo import ZoneInfo

APP_DIR = Path(__file__).resolve().parents[1]
if str(APP_DIR) not in sys.path:
    sys.path.insert(0, str(APP_DIR))

from fond_web.core.calculator import calc_profit_from_current_amount
from fond_web.services.market_clock import get_market_clock


class CalculatorTests(unittest.TestCase):
    def test_zero_change_has_zero_profit(self):
        self.assertEqual(calc_profit_from_current_amount(10_000, 0), 0)

    def test_positive_change_is_reversed_from_current_amount(self):
        profit = calc_profit_from_current_amount(10_100, 1)
        self.assertAlmostEqual(profit, 100, places=6)


class MarketClockTests(unittest.TestCase):
    timezone = ZoneInfo("Asia/Shanghai")

    def test_weekday_morning_session_is_trading(self):
        now = dt.datetime(2026, 6, 22, 10, 0, tzinfo=self.timezone)
        result = get_market_clock(now)
        self.assertTrue(result["is_trading"])
        self.assertEqual(result["status"], "交易中")

    def test_weekday_lunch_break_is_not_trading(self):
        now = dt.datetime(2026, 6, 22, 12, 0, tzinfo=self.timezone)
        result = get_market_clock(now)
        self.assertFalse(result["is_trading"])
        self.assertEqual(result["status"], "午间休市")

    def test_weekend_is_not_trading(self):
        now = dt.datetime(2026, 6, 21, 10, 0, tzinfo=self.timezone)
        result = get_market_clock(now)
        self.assertFalse(result["is_trading"])
        self.assertEqual(result["status"], "非交易日")


if __name__ == "__main__":
    unittest.main()
