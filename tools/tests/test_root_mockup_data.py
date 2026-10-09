"""The actual ledger supplies totals and transaction groups in the root mockup."""
import decimal
import json
import os
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get(
    "MOCKUP_PATH", ROOT / "docs/design/mockups/root-screens.html",
))
RUNTIME = ROOT / "tools/tests/mockup_runtime.cjs"


def evaluate(expression):
    script = "const {loadMockup}=require(process.argv[1]);" \
        "const app=loadMockup(process.argv[2]);" \
        "process.stdout.write(JSON.stringify(app.run(process.argv[3])));"
    result = subprocess.run(
        ["node", "-e", script, str(RUNTIME), str(MOCKUP), expression],
        capture_output=True, text=True, check=False,
    )
    if result.returncode:
        raise AssertionError(result.stdout + result.stderr)
    return json.loads(result.stdout)


class RootMockupDataTests(unittest.TestCase):
    def test_actual_ledger_is_exact_and_matches_month_totals(self):
        data = evaluate("({ledger:D.ledger, income:D.income, expense:D.expense, "
                        "cats:D.cats, weeks:D.weeks, count:D.transactionCount})")
        self.assertIsNotNone(data.get("ledger"), "The mockup needs one actual ledger")
        ledger = data["ledger"]
        self.assertEqual(len(ledger), 23)
        self.assertEqual(len({entry["id"] for entry in ledger}), 23)
        money = decimal.Decimal
        income = sum((money(x["amount"]) for x in ledger if money(x["amount"]) > 0), money(0))
        expense = -sum((money(x["amount"]) for x in ledger if money(x["amount"]) < 0), money(0))
        self.assertEqual(income, money("3410.00"))
        self.assertEqual(expense, money("1378.22"))
        self.assertEqual(money(str(data["income"])), income)
        self.assertEqual(money(str(data["expense"])), expense)
        self.assertEqual(data["count"], 23)
        for entry in ledger:
            self.assertRegex(entry["amount"], r"^-?\d+\.\d{2}$")
            self.assertEqual(entry["amountMinor"], int(money(entry["amount"]) * 100))
        category_totals = {}
        for entry in ledger:
            if money(entry["amount"]) < 0:
                category_totals[entry["category"]] = category_totals.get(entry["category"], money(0)) - money(entry["amount"])
        self.assertEqual({key: money(str(value)) for key, value in data["cats"]}, category_totals)
        for week in data["weeks"]:
            records = [x for x in ledger if week["start"] <= int(x["date"][-2:]) <= week["end"]]
            self.assertEqual(money(str(week["inc"])), sum((money(x["amount"]) for x in records if money(x["amount"]) > 0), money(0)))
            self.assertEqual(money(str(week["exp"])), -sum((money(x["amount"]) for x in records if money(x["amount"]) < 0), money(0)))

    def test_recent_records_and_day_totals_are_preserved(self):
        data = evaluate("({ledger:D.ledger, weeks:D.weeks, html:screenTransactions()})")
        self.assertIsNotNone(data.get("ledger"), "The mockup needs one actual ledger")
        ledger = data["ledger"]
        money = decimal.Decimal
        recent = [x for x in ledger if "2026-09-21" <= x["date"] <= "2026-09-24"]
        self.assertEqual(-sum((money(x["amount"]) for x in recent), money(0)), money("137.97"))
        current = next(x for x in data["weeks"] if x.get("cur"))
        self.assertEqual(money(str(current["exp"])), money("137.97"))
        self.assertEqual({x["title"]: x["amount"] for x in recent}, {
            "Supermarket": "-38.20", "Coffee": "-3.60", "Pharmacy": "-18.03",
            "Lunch": "-12.40", "Video streaming": "-12.99", "Market": "-52.75",
        })
        html = data["html"]
        for title, total in [("Today · Thu 24 Sep", "−€41.80"),
                             ("Yesterday · Wed 23 Sep", "−€30.43"),
                             ("Tue 22 Sep", "−€65.74")]:
            self.assertIn(title, html)
            self.assertIn(total, html)
        self.assertIn("23 transactions", html)
        for entry in ledger:
            self.assertIn(entry["title"], html)
        self.assertEqual(html.count('class="gh gh-bar"'), len({x["date"] for x in ledger}))


if __name__ == "__main__":
    unittest.main()
