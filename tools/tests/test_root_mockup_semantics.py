"""Check row color cascade from CSS source; this does not render contrast."""
import json
import os
import pathlib
import re
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
MOCKUP = pathlib.Path(os.environ.get(
    "MOCKUP_PATH", ROOT / "docs/design/mockups/root-screens.html",
))


def class_color_rules(css):
    """Collect simple class-descendant rules that can color the tested amounts."""
    rules = []
    for order, match in enumerate(re.finditer(r"([^{}]+)\{([^{}]*)\}", css)):
        declaration = re.search(r"(?:^|;)\s*color\s*:\s*([^;]+)", match[2])
        if not declaration:
            continue
        for selector in match[1].strip().split(","):
            selector = selector.strip()
            if not re.fullmatch(r"(?:\.[\w-]+)+(?:\s+(?:\.[\w-]+)+)*", selector):
                continue
            chain = [set(re.findall(r"\.([\w-]+)", part))
                     for part in selector.split()]
            rules.append((sum(map(len, chain)), order, chain,
                          declaration[1].strip()))
    return rules


def winning_color(rules, path):
    matches = []
    for specificity, order, chain, color in rules:
        if not chain[-1] <= path[-1]:
            continue
        cursor = len(path) - 2
        for classes in reversed(chain[:-1]):
            while cursor >= 0 and not classes <= path[cursor]:
                cursor -= 1
            if cursor < 0:
                break
            cursor -= 1
        else:
            matches.append((specificity, order, color))
    return max(matches)[2] if matches else None


class RootMockupSemanticsTests(unittest.TestCase):
    def test_income_row_color_wins_in_page_and_lead_appearances(self):
        source = MOCKUP.read_text()
        css = re.search(r"<style>(.*?)</style>", source, re.S)[1]
        rules = class_color_rules(css)
        for appearance in [set(), {"dark"}, {"ink"}, {"dark", "ink"}]:
            for surface, token in [("page", "--pos"), ("lead", "--lead-pos")]:
                with self.subTest(appearance=appearance, surface=surface):
                    ancestors = [{"app"} | appearance, {surface}, {"rows"},
                                 {"row"}, {"row-main"}, {"amt"}]
                    self.assertEqual(winning_color(rules, ancestors + [{"a", "pos"}]),
                                     "var(" + token + ")")
                    self.assertEqual(winning_color(rules, ancestors + [{"a"}]),
                                     "var(--label)")
                    self.assertEqual(winning_color(rules, ancestors + [{"a", "neg"}]),
                                     "var(--label)")
        # The scoped override must not change the existing hero amount color.
        self.assertEqual(winning_color(rules, [{"app"}, {"lead"}, {"hero"}]),
                         "var(--lead-ink)")

    def test_income_rows_keep_sign_label_and_semantic_class(self):
        script = """
const {loadMockup} = require('./tools/tests/mockup_runtime.cjs');
const app = loadMockup(process.argv[1]);
app.run("S.screen='transactions'; render();");
console.log(JSON.stringify(app.document.querySelectorAll('.row')
  .filter(row => row.querySelector('.a.pos'))
  .map(row => ({label: row.querySelector('.s').textContent,
                amount: row.querySelector('.a.pos').textContent}))));
"""
        result = subprocess.run(["node", "-e", script, str(MOCKUP)], cwd=ROOT,
                                capture_output=True, text=True, check=False, timeout=20)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(json.loads(result.stdout), [
            {"label": "Income · Everyday", "amount": "+€210.00"},
            {"label": "Income · Everyday", "amount": "+€3,200.00"},
        ])

    def test_generated_income_rows_keep_color_in_filtered_and_flow_views(self):
        script = """
const {loadMockup} = require('./tools/tests/mockup_runtime.cjs');
const results = [];
for (const dark of [false, true]) for (const lead of ['paper', 'ink']) {
  for (const view of ['transactions', 'filtered', 'flow-lead', 'flow-page']) {
    const app = loadMockup(process.argv[1]);
    app.run(`S.dark=${dark}; S.lead='${lead}'; S.screen='${view.startsWith('flow') ? 'overview' : 'transactions'}';`);
    if (view === 'filtered') app.run("UI.filters.Type='Income';");
    if (view.startsWith('flow')) app.run("UI.flow='Flow';");
    if (view === 'flow-page') app.run("UI.dashboard=['accounts', 'cashflow'];");
    app.run('render();');
    if (view.startsWith('flow')) app.document.querySelector('[data-action="flow-list"]').click();
    const rows = app.document.querySelectorAll('.row').map(row => {
      const amount = row.querySelector('.a');
      const path = []; let node = amount;
      while (node) { path.unshift((node.getAttribute('class') || '').split(/\\s+/)); node = node.parentElement; }
      return {title: row.querySelector('.t')?.textContent,
              label: row.querySelector('.s')?.textContent,
              amount: amount?.textContent || '', path};
    });
    results.push({dark, lead, view, rows});
  }
}
console.log(JSON.stringify(results));
"""
        result = subprocess.run(["node", "-e", script, str(MOCKUP)], cwd=ROOT,
                                capture_output=True, text=True, check=False, timeout=20)
        self.assertEqual(result.returncode, 0, result.stderr)
        source = MOCKUP.read_text()
        rules = class_color_rules(re.search(r"<style>(.*?)</style>", source, re.S)[1])
        for render in json.loads(result.stdout):
            with self.subTest(dark=render["dark"], lead=render["lead"], view=render["view"]):
                wanted = {"Income"} if render["view"].startswith("flow") else {"Salary", "Freelance"}
                incomes = [row for row in render["rows"] if row["title"] in wanted]
                self.assertEqual({row["title"] for row in incomes}, wanted)
                for row in incomes:
                    self.assertTrue(row["amount"].startswith("+€"))
                    self.assertIn("Income", row["title"] + " " + row["label"])
                    path = [set(classes) for classes in row["path"]]
                    self.assertIn("pos", path[-1])
                    token = "--lead-pos" if any("lead" in classes for classes in path) else "--pos"
                    self.assertEqual(winning_color(rules, path), "var(" + token + ")")
                for row in render["rows"]:
                    if row["title"] not in wanted and row["amount"]:
                        self.assertNotIn("pos", row["path"][-1])


if __name__ == "__main__":
    unittest.main()
