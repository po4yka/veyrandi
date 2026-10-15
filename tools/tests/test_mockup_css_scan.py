"""Equivalent bounded CSS scan for the existing glass-selector audit."""
import json
import os
import pathlib
import re
import random
import subprocess
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]


class GlassShadowScanTests(unittest.TestCase):
    def test_scan_keeps_the_original_regex_selector_contract(self):
        from test_mockup_device_chrome import glass_shadow_selectors
        samples = [
            "", "unclosed suffix without rules", ".glass{box-shadow:var(--glass-shadow)}",
            "/* context */ .glass,.glass:active{a:1;box-shadow:var(--glass-shadow);a:2}",
            "@media x{.glass{box-shadow:var(--glass-shadow)}}",
            "{{.glass{a:var(--glass-shadow)} .glass:active{a:var(--glass-shadow)}",
            ".first{a:var(--glass-shadow);.second{b:var(--glass-shadow)}",
            ".plain{a:1}.glass{a:var(--glass-shadow)}trailing non-CSS",
            ".plain{a:1}var(--glass-shadow){x} .glass{a:var(--glass-shadow)",
        ]
        for sample in samples:
            with self.subTest(sample=sample):
                expected = re.findall(r'([^{}]+)\{[^}]*var\(--glass-shadow\)', sample)
                self.assertEqual(glass_shadow_selectors(sample), expected)

    def test_small_nested_and_malformed_spans_match_the_previous_scan(self):
        from test_mockup_device_chrome import glass_shadow_selectors
        rng = random.Random(271828)
        atoms = ['{', '}', '.glass', '.other', ' ', 'var(--glass-shadow)', '/* comment */', 'a:1;']
        for _ in range(1000):
            sample = ''.join(rng.choices(atoms, k=rng.randrange(25)))
            expected = re.findall(r'([^{}]+)\{[^}]*var\(--glass-shadow\)', sample)
            self.assertEqual(glass_shadow_selectors(sample), expected, sample)

    def test_real_glass_selector_audit_finishes_within_bounded_subprocess(self):
        command = [sys.executable, '-m', 'unittest',
                   'test_mockup_device_chrome.ReviewFollowUpTests.test_only_glass_uses_the_glass_shadow', '-v']
        env = dict(os.environ, PYTHONPATH=str(ROOT / 'tools/tests'))
        result = subprocess.run(command, cwd=ROOT, env=env, capture_output=True, text=True, timeout=3)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_large_brace_free_input_finishes_and_keeps_no_match(self):
        code = ("import json; from test_mockup_device_chrome import glass_shadow_selectors; "
                "print(json.dumps(glass_shadow_selectors('x' * 1000000)))")
        env = dict(os.environ, PYTHONPATH=str(ROOT / 'tools/tests'))
        result = subprocess.run([sys.executable, '-c', code], cwd=ROOT, env=env,
                                capture_output=True, text=True, timeout=3, check=True)
        self.assertEqual(json.loads(result.stdout), [])
