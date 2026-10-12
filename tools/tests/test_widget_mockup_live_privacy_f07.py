"""Live Activity permission projection, including accessible output; no device lock claim."""
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]


class LiveActivityPrivacyTests(unittest.TestCase):
    def test_names_and_values_require_permission_in_every_live_activity_region(self):
        script = r"""
const assert = require('node:assert/strict');
const {loadMockup} = require('./tools/tests/mockup_runtime.cjs');
const app = loadMockup('docs/design/mockups/widgets.html');
for (const hidden of [false, true]) for (const allowed of [true, false, true]) {
  app.run(`S.hidden=${hidden}; S.lockAmounts=${allowed}; D.trip.n='Private trip name';`);
  app.nodes.stage.innerHTML = app.run('syLiveBoard()');
  for (const selector of ['.sy-la', '.sy-isl-m', '.sy-isl-c', '.sy-isl-x']) {
    const region = app.document.querySelector(selector);
    const output = region.textContent + ' ' + region.getAttribute('aria-label');
    if (allowed && !hidden) {
      assert.ok(output.includes('Private trip name'), selector);
      if (['.sy-la', '.sy-isl-x'].includes(selector)) assert.ok(output.includes('412.00'), selector);
    } else {
      for (const privateText of ['Private trip name', '412.00', '900.00'])
        assert.ok(!output.includes(privateText), `${selector} exposes ${privateText}; allowed=${allowed}, hidden=${hidden}`);
      assert.ok(output.includes('Trip'), selector + ' retains a generic title');
    }
  }
  assert.ok(app.document.querySelector('.sy-la').textContent.includes('Day 3 of 7'));
}
"""
        result = subprocess.run(['node', '-e', script], cwd=ROOT, capture_output=True, text=True, timeout=20)
        self.assertEqual(result.returncode, 0, result.stderr)
