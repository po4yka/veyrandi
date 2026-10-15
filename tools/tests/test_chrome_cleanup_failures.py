"""Owned process cleanup must not mask launch errors or leak launcher resources."""
import os
import pathlib
import signal
import subprocess
import tempfile
import unittest
from unittest import mock

import chrome_capacity
import chrome_process


class ChromeCleanupFailureTests(unittest.TestCase):
    def launch_with_group_denied(self, body, timeout):
        self.launched = []
        original = subprocess.Popen

        def capture(*args, **kwargs):
            process = original(*args, **kwargs)
            self.launched.append(process)
            return process

        with tempfile.TemporaryDirectory() as temporary:
            browser = pathlib.Path(temporary) / 'browser'
            browser.write_text('#!/bin/bash\n' + body + '\n')
            browser.chmod(0o755)
            with mock.patch.object(chrome_capacity, 'LEASE_DIRECTORY', pathlib.Path(temporary) / 'leases'), \
                    mock.patch.object(chrome_process.subprocess, 'Popen', side_effect=capture), \
                    mock.patch.object(chrome_process.os, 'killpg', side_effect=PermissionError('group denied')):
                try:
                    chrome_process.run_chrome([str(browser)], profile=pathlib.Path(temporary) / 'profile',
                                              timeout=timeout)
                except BaseException as error:
                    return error
        self.fail('Group cleanup denial must never return a successful browser result.')

    def tearDown(self):
        for process in getattr(self, 'launched', []):
            if process.poll() is None:
                os.killpg(process.pid, signal.SIGKILL)
            process.communicate(timeout=3)

    def test_group_denial_preserves_timeout_and_reaps_owned_launcher(self):
        failure = self.launch_with_group_denied('exec sleep 60', timeout=0.1)
        with self.subTest(boundary='original failure'):
            self.assertIsInstance(failure, subprocess.TimeoutExpired)
        process = self.launched[0]
        with self.subTest(boundary='launcher reaped'):
            self.assertIsNotNone(process.poll())
        with self.subTest(boundary='owned pipes closed'):
            self.assertTrue(process.stdout.closed and process.stderr.closed)
        with self.subTest(boundary='cleanup failure remains visible'):
            self.assertIsInstance(failure.__cause__, PermissionError)

    def test_group_denial_preserves_browser_exit_and_captured_stderr(self):
        failure = self.launch_with_group_denied('echo concrete-browser-failure >&2; exit 7', timeout=3)
        self.assertIsInstance(failure, subprocess.CalledProcessError)
        self.assertEqual(failure.returncode, 7)
        self.assertIn('concrete-browser-failure', failure.stderr)
        self.assertIsInstance(failure.__cause__, PermissionError)

    def test_group_denial_after_success_is_still_an_explicit_failure(self):
        failure = self.launch_with_group_denied('echo original-success; exit 0', timeout=3)
        self.assertIsInstance(failure, PermissionError)
        self.assertIsNotNone(self.launched[0].poll())
        self.assertTrue(self.launched[0].stdout.closed and self.launched[0].stderr.closed)
