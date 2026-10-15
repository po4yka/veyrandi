"""Nonzero owned browser output must remain visible in the worker's traceback."""
import pathlib
import subprocess
import tempfile
import traceback
import unittest
from unittest import mock

import chrome_capacity
import chrome_process


class ChromeExitDiagnosticTests(unittest.TestCase):
    STDERR = 'synthetic Chrome renderer diagnostic\nsecond exact diagnostic line\n'
    STDOUT = 'synthetic captured DOM stdout\n'

    def failure(self, *, empty_stderr=False, denied_cleanup=False, large_stderr=False):
        with tempfile.TemporaryDirectory() as temporary:
            root = pathlib.Path(temporary)
            browser = root / 'browser'
            stderr = '' if empty_stderr else "printf 'synthetic Chrome renderer diagnostic\\nsecond exact diagnostic line\\n' >&2\n"
            if large_stderr:
                stderr = "printf '%020000d\\n' 0 >&2\n"
            browser.write_text("#!/bin/sh\nprintf 'synthetic captured DOM stdout\\n'\n" + stderr + 'exit 2\n')
            browser.chmod(0o700)
            with mock.patch.object(chrome_capacity, 'LEASE_DIRECTORY', root / 'leases'), \
                    self.assertRaises(subprocess.CalledProcessError) as caught:
                if denied_cleanup:
                    with mock.patch.object(chrome_process.os, 'killpg', side_effect=PermissionError('synthetic cleanup denied')):
                        chrome_process.run_chrome([str(browser)], profile=root / 'profile', timeout=5)
                else:
                    chrome_process.run_chrome([str(browser)], profile=root / 'profile', timeout=5)
            return caught.exception

    def test_nonzero_exit_prints_captured_stderr_and_preserves_original_failure(self):
        error = self.failure()
        self.assertEqual(error.returncode, 2)
        self.assertEqual(error.stdout, self.STDOUT)
        self.assertEqual(error.stderr, self.STDERR)
        self.assertIn('--no-first-run', error.cmd)
        rendered = ''.join(traceback.format_exception(error))
        self.assertIn('Owned browser stderr:\n' + self.STDERR, rendered)
        self.assertNotIn(self.STDOUT, rendered)

    def test_empty_stderr_is_explicit_in_the_printed_failure(self):
        error = self.failure(empty_stderr=True)
        self.assertEqual(error.stderr, '')
        self.assertIn('Owned browser stderr:\n<empty>', ''.join(traceback.format_exception(error)))

    def test_large_stderr_note_is_bounded_and_explicit_without_losing_original_output(self):
        error = self.failure(large_stderr=True)
        self.assertEqual(error.stderr, '0' * 20000 + '\n')
        notes = '\n'.join(getattr(error, '__notes__', ()))
        self.assertIn('characters omitted; full stderr retained in exception.stderr', notes)
        self.assertLess(len(notes), 17000)
        self.assertIn(error.stderr[:100], notes)
        self.assertTrue(notes.endswith(error.stderr[-100:]))

    def test_cleanup_denial_keeps_browser_stderr_and_original_exit_visible(self):
        error = self.failure(denied_cleanup=True)
        self.assertEqual(error.returncode, 2)
        self.assertEqual(error.stderr, self.STDERR)
        self.assertIsInstance(error.__cause__, PermissionError)
        rendered = ''.join(traceback.format_exception(error))
        self.assertIn('synthetic cleanup denied', rendered)
        self.assertIn('Owned browser stderr:\n' + self.STDERR, rendered)


if __name__ == '__main__':
    unittest.main()
