"""Analytics navigation keeps the selected range, dates, and fixture values aligned."""
import json
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]


def navigate(script):
    result = subprocess.run(
        ["node", "-e", "const {loadMockup}=require('./tools/tests/mockup_runtime.cjs');"
         "const page=loadMockup('docs/design/mockups/root-screens-v2.html');"
         "page.run('render()');" + script], cwd=ROOT, capture_output=True,
        text=True, timeout=20, check=False,
    )
    if result.returncode:
        raise AssertionError(result.stderr + result.stdout)
    return json.loads(result.stdout)


class RootMockupPeriodTests(unittest.TestCase):
    def test_week_stepper_uses_covered_weeks_and_exact_totals(self):
        result = navigate("""
page.document.querySelector('[data-go="analytics"]').click();
page.document.querySelector('[data-action="segment:Period:Week"]').click();
page.document.querySelector('[data-action="period:previous"]').click();
console.log(JSON.stringify(page.document.getElementById('scroll').textContent));
""")
        self.assertIn("14–20 Sep 2026", result)
        self.assertIn("€227.98", result)
        self.assertNotIn("No demo data", result)

    def test_year_stepper_names_missing_year_without_fabricating_zero(self):
        result = navigate("""
page.document.querySelector('[data-go="analytics"]').click();
page.document.querySelector('[data-action="segment:Period:Year"]').click();
page.document.querySelector('[data-action="period:previous"]').click();
const previous=page.document.getElementById('scroll').textContent;
page.document.querySelector('[data-action="period:next"]').click();
console.log(JSON.stringify({previous, current:page.document.getElementById('scroll').textContent}));
""")
        self.assertIn("No demo data for 2025", result["previous"])
        self.assertNotIn("€0.00", result["previous"])
        self.assertIn("€1,378.22", result["current"])
        self.assertIn("September only", result["current"])


    def test_partial_week_names_missing_fixture_coverage(self):
        result = navigate("""
page.document.querySelector('[data-go="analytics"]').click();
page.document.querySelector('[data-action="segment:Period:Week"]').click();
for(let i=0;i<3;i++) page.document.querySelector('[data-action="period:previous"]').click();
console.log(JSON.stringify(page.document.querySelector('.lead').textContent));
""")
        self.assertIn("31 Aug–6 Sep 2026", result)
        self.assertIn("September records only", result)
        self.assertIn("€826.65", result)
        self.assertNotIn("in progress", result)


if __name__ == "__main__":
    unittest.main()
