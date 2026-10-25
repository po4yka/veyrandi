"""Real public mockup VM failures retain their deadline and bounded diagnostics."""
import json
import math
import pathlib
import subprocess
import tempfile
import unittest


ROOT = pathlib.Path(__file__).resolve().parents[2]
RUNTIME = ROOT / 'tools/tests/mockup_runtime.cjs'
PREFIX = 'mockup-vm-timeout '


class MockupVMTimeoutDiagnosticsTests(unittest.TestCase):
    def evaluate(self, initial='', action=''):
        with tempfile.TemporaryDirectory(prefix='private-mockup-fixture-') as directory:
            fixture = pathlib.Path(directory) / 'private-fixture.html'
            fixture.write_text('<script>' + initial + '</script>')
            source = (f'const {{loadMockup}} = require({json.dumps(str(RUNTIME))}); '
                      f'const page = loadMockup({json.dumps(str(fixture))}); ' + action)
            return subprocess.run(['node', '-e', source], cwd=ROOT,
                                  capture_output=True, text=True, timeout=15)

    def assert_timeout(self, result, phase):
        self.assertNotEqual(result.returncode, 0, result.stdout)
        self.assertIn('ERR_SCRIPT_EXECUTION_TIMEOUT', result.stderr)
        self.assertIn('Script execution timed out after 3000ms', result.stderr)
        self.assertEqual(result.stdout, '')
        lines = [line for line in result.stderr.splitlines() if line.startswith(PREFIX)]
        self.assertEqual(len(lines), 1, result.stderr)
        metadata = json.loads(lines[0][len(PREFIX):])
        self.assertEqual(set(metadata), {'phase', 'wall_ms', 'cpu_user_us', 'cpu_system_us'})
        self.assertEqual(metadata['phase'], phase)
        for key in ('wall_ms', 'cpu_user_us', 'cpu_system_us'):
            self.assertIsInstance(metadata[key], (float, int))
            self.assertTrue(math.isfinite(metadata[key]))
            self.assertGreaterEqual(metadata[key], 0)
        self.assertGreater(metadata['wall_ms'], 0)

    def test_actual_initialization_timeout_still_fails_with_init_metadata(self):
        self.assert_timeout(self.evaluate('while (true) {}'), 'init')

    def test_actual_public_run_timeout_still_fails_with_run_metadata(self):
        self.assert_timeout(self.evaluate(action='page.run("while (true) {}");'), 'run')

    def test_success_preserves_return_value_without_diagnostics(self):
        result = self.evaluate('const answer = 42;', 'console.log(page.run("answer"));')
        self.assertEqual((result.returncode, result.stdout, result.stderr), (0, '42\n', ''))

    def test_ordinary_error_identity_is_preserved_without_diagnostics(self):
        result = self.evaluate(action='''
const expected = page.run('globalThis.original = new Error("ordinary"); original');
try { page.run('throw original'); process.exitCode = 1; }
catch (actual) { console.log(actual === expected); }
''')
        self.assertEqual((result.returncode, result.stdout, result.stderr), (0, 'true\n', ''))

    def test_uncaught_ordinary_error_still_fails_without_timeout_metadata(self):
        for initial, action in [('throw new Error("ordinary-init");', ''),
                                ('', '''page.run('throw new Error("ordinary-run")');''')]:
            with self.subTest(initialization=bool(initial)):
                result = self.evaluate(initial, action)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn('Error: ordinary-', result.stderr)
                self.assertNotIn('SyntaxError', result.stderr)
                self.assertNotIn(PREFIX, result.stderr)

    def test_diagnostic_write_failure_does_not_replace_actual_timeout(self):
        result = self.evaluate(action='''
process.stderr.write = () => { throw new Error('diagnostic sink unavailable'); };
try { page.run('while (true) {}'); }
catch (error) { console.log(error.code + ':' + error.message); process.exitCode = 1; }
''')
        self.assertEqual(result.returncode, 1)
        self.assertEqual(result.stdout,
                         'ERR_SCRIPT_EXECUTION_TIMEOUT:Script execution timed out after 3000ms\n')
        self.assertEqual(result.stderr, '')
