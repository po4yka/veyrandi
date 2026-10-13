"""Contract of tools/native-chrome-probe.sh: native glass references from a throwaway Simulator."""
import os
import pathlib
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
SCRIPT = ROOT / 'tools/native-chrome-probe.sh'
PROBE = ROOT / 'tools/native-chrome-probe'


class NativeChromeProbeTests(unittest.TestCase):
    def test_script_is_an_executable_strict_bash_script(self):
        self.assertTrue(os.access(SCRIPT, os.X_OK))
        text = SCRIPT.read_text()
        self.assertTrue(text.startswith('#!/bin/bash\n'))
        self.assertIn('set -euo pipefail', text)
        subprocess.run(['bash', '-n', str(SCRIPT)], check=True)

    def test_extra_arguments_stop_before_any_simulator_work(self):
        result = subprocess.run(['bash', str(SCRIPT), 'a', 'b', 'c'], capture_output=True, text=True, timeout=30, check=False)
        self.assertEqual(result.returncode, 2)
        self.assertIn('Usage:', result.stderr)

    def test_cleanup_is_armed_before_the_simulator_and_removes_it_and_the_build_folder(self):
        text = SCRIPT.read_text()
        self.assertIn('trap cleanup EXIT', text)
        cleanup = text[text.index('cleanup() {'):text.index('trap cleanup EXIT')]
        for step in ('xcrun simctl shutdown', 'xcrun simctl delete', 'rm -rf "$work"'):
            self.assertIn(step, cleanup)
        self.assertLess(text.index('trap cleanup EXIT'), text.index('xcrun simctl create'))

    def test_screenshots_go_to_the_ignored_output_folder_in_every_variant(self):
        text = SCRIPT.read_text()
        self.assertIn('.local-output/native-chrome-probe/', text)
        for variant in ('light', 'dark', 'contrast-light', 'contrast-dark'):
            self.assertIn(variant, text)
        self.assertIn('increase_contrast enabled', text)
        self.assertIn('increase_contrast disabled', text)

    def test_probe_project_covers_the_glass_chrome(self):
        for path in ('project.yml', 'App/App.swift', 'UITests/ProbeTests.swift'):
            self.assertTrue((PROBE / path).is_file(), path)
        app = (PROBE / 'App/App.swift').read_text()
        for part in ('TabView', 'NavigationStack', 'Menu', '.presentationDetents([.medium])', 'StripesPage'):
            self.assertIn(part, app)
        # The tab bar uses the Veyrandi tab set, so the mockup tab bar compares one to one.
        for label, symbol in (('Overview', 'square.grid.2x2'), ('Transactions', 'list.bullet.rectangle'), ('Planning', 'calendar.badge.clock'),
                              ('Capital', 'building.columns'), ('Analytics', 'chart.bar.xaxis')):
            self.assertIn(f'Tab("{label}", systemImage: "{symbol}")', app)
        tests = (PROBE / 'UITests/ProbeTests.swift').read_text()
        for shot in ('01_top', '02_scrolled', '03_menu', '04_medium', '05_large', '06_lens'):
            self.assertIn(shot, tests)
        # A missing output folder or a failed write fails the UI test instead of an empty screenshot folder.
        self.assertIn('XCTUnwrap(ProcessInfo.processInfo.environment["PROBE_OUT"])', tests)
        self.assertIn('try data.write', tests)
        self.assertNotIn('try?', tests)

    def test_missing_xcodegen_stops_before_any_simulator_work(self):
        text = SCRIPT.read_text()
        self.assertLess(text.index('command -v xcodegen'), text.index('xcrun simctl create'))
        self.assertIn('rmdir "$out"', text[text.index('cleanup() {'):text.index('trap cleanup EXIT')])


if __name__ == '__main__':
    unittest.main()
