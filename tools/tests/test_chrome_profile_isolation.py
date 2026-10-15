"""Browser ownership contract; geometry stays in the actual browser suites."""
import html
import json
import os
import pathlib
import selectors
import signal
import subprocess
import sys
import tempfile
import time
import unittest
from unittest import mock

import chrome_process
import chrome_capacity
import test_root_mockup_signature as signature


class ChromeProfileIsolationTests(unittest.TestCase):
    def test_each_batch_uses_a_unique_owned_profile_and_skips_first_run(self):
        launches = []
        processes = []

        def capture(command, **options):
            host = pathlib.Path(command[-1].removeprefix('file://'))
            self.assertTrue(host.is_file())
            count = len(list(host.parent.glob('case-*.html')))
            profiles = [value.removeprefix('--user-data-dir=') for value in command
                        if value.startswith('--user-data-dir=')]
            launches.append((command, profiles, host.parent, options))
            payload = html.escape(json.dumps([json.dumps({'case': i}) for i in range(count)]))
            process = mock.Mock(pid=54321, returncode=0)
            process.communicate.return_value = ('<pre id="__out">' + payload + '</pre>', '')
            processes.append(process)
            return process

        cases = [('screen=capital', '', 'return {case:0};')] * (signature.CHROME_BATCH + 1)
        with tempfile.TemporaryDirectory() as capacity, \
                mock.patch.object(chrome_capacity, 'LEASE_DIRECTORY', pathlib.Path(capacity) / 'leases'), \
                mock.patch.object(chrome_process.subprocess, 'Popen', side_effect=capture), \
                mock.patch.object(chrome_process.os, 'killpg'), \
                mock.patch.object(chrome_process.time, 'monotonic', return_value=0):
            result = signature.chrome_cases(cases)
        self.assertEqual(len(result), len(cases))
        self.assertEqual(len(launches), 2)
        owned_profiles = []
        for command, profiles, folder, options in launches:
            self.assertEqual(len(profiles), 1, 'Every browser launch needs an owned profile.')
            profile = pathlib.Path(profiles[0])
            self.assertEqual(profile.parent, folder)
            self.assertEqual(profile.name, 'profile')
            owned_profiles.append(profile)
            self.assertIn('--no-first-run', command)
            self.assertIn('--no-default-browser-check', command)
            self.assertTrue(options['text'])
            self.assertTrue(options['start_new_session'])
        self.assertNotEqual(*owned_profiles)
        self.assertEqual([process.communicate.call_args_list[0].kwargs['timeout'] for process in processes],
                         [90 + 30 * signature.CHROME_BATCH, 120])
        self.assertTrue(all(not profile.parent.exists() for profile in owned_profiles))


class SharedChromeOwnershipTests(unittest.TestCase):
    def test_shared_single_page_helper_never_uses_default_browser_profile(self):
        import test_mockup_design_audit_p1 as single
        launches = []
        process = mock.Mock(pid=54321, returncode=0)
        process.communicate.return_value = ('<pre id="__out">{}</pre>', '')

        def capture(command, **options):
            launches.append((command, options))
            return process

        with tempfile.TemporaryDirectory() as capacity, \
                mock.patch.object(chrome_capacity, 'LEASE_DIRECTORY', pathlib.Path(capacity) / 'leases'), \
                mock.patch.object(chrome_process.subprocess, 'Popen', side_effect=capture), \
                mock.patch.object(chrome_process.os, 'killpg'), \
                mock.patch.object(chrome_process.time, 'monotonic', return_value=0):
            single.chrome_page('widgets.html', '', 'return {};')
        command, options = launches[0]
        profiles = [value for value in command if value.startswith('--user-data-dir=')]
        self.assertEqual(len(profiles), 1, 'The shared render must own a profile, not Chrome default.')
        self.assertIn('--no-first-run', command)
        self.assertIn('--no-default-browser-check', command)
        self.assertTrue(options.get('start_new_session'), 'Only an owned process group may be cleaned up.')
        process.communicate.assert_any_call(timeout=120)

    def test_device_chrome_render_uses_the_same_owned_process(self):
        import test_mockup_device_chrome as device
        process = mock.Mock(pid=54321, returncode=0)
        process.communicate.return_value = ('<pre id="__out">{}</pre>', '')
        with tempfile.TemporaryDirectory() as capacity, \
                mock.patch.object(chrome_capacity, 'LEASE_DIRECTORY', pathlib.Path(capacity) / 'leases'), \
                mock.patch.object(chrome_process.subprocess, 'Popen', return_value=process) as launch, \
                mock.patch.object(chrome_process.os, 'killpg'), \
                mock.patch.object(chrome_process.time, 'monotonic', return_value=0):
            self.assertEqual(device.render('widgets.html', '', 'return {};'), {})
        self.assertTrue(launch.call_args.kwargs['start_new_session'])
        self.assertEqual(sum(arg.startswith('--user-data-dir=') for arg in launch.call_args.args[0]), 1)
        process.communicate.assert_any_call(timeout=120)


class ChromeProcessLifetimeTests(unittest.TestCase):
    def test_timeout_reaps_owned_descendants_and_leaves_unrelated_process_alive(self):
        with tempfile.TemporaryDirectory() as temporary:
            folder = pathlib.Path(temporary)
            child_pid = folder / 'child.pid'
            launcher = folder / 'browser'
            launcher.write_text(
                '#!/bin/bash\nsleep 60 &\n'
                f'echo $! > "{child_pid}"\necho ready\nwait\n')
            launcher.chmod(0o755)
            unrelated = subprocess.Popen([sys.executable, '-c', 'import time;time.sleep(60)'],
                                         start_new_session=True)
            launch = subprocess.Popen
            processes = []

            def start_owned(command, **options):
                process = launch(command, **options)
                processes.append(process)

                def timeout_after_startup(*, timeout):
                    self.assertEqual(timeout, 1)
                    with selectors.DefaultSelector() as ready:
                        ready.register(process.stdout, selectors.EVENT_READ)
                        self.assertTrue(ready.select(timeout=10), 'Owned launcher did not reach its startup barrier.')
                        self.assertEqual(process.stdout.readline().strip(), 'ready')
                    self.assertTrue(child_pid.exists(), 'Owned child must start before timeout injection.')
                    raise subprocess.TimeoutExpired(command, timeout)

                process.communicate = timeout_after_startup
                return process

            try:
                with mock.patch.object(chrome_capacity, 'LEASE_DIRECTORY', folder / 'leases'), \
                        mock.patch.object(chrome_process.time, 'monotonic', return_value=0), \
                        mock.patch.object(chrome_process.subprocess, 'Popen', side_effect=start_owned):
                    with self.assertRaises(subprocess.TimeoutExpired) as failure:
                        chrome_process.run_chrome([str(launcher)], profile=folder / 'profile', timeout=1)
                self.assertEqual(failure.exception.timeout, 1)
                self.assertEqual(len(processes), 1)
                self.assertIsNotNone(processes[0].returncode, 'Owned launcher must be reaped.')
                self.assertIsNone(unrelated.poll())
                self.assertTrue(child_pid.exists(), 'Owned child must start before the timeout.')
                pid = int(child_pid.read_text())
                deadline = time.monotonic() + 3
                state = ''
                while time.monotonic() < deadline:
                    state = subprocess.run(['ps', '-o', 'stat=', '-p', str(pid)], capture_output=True,
                                           text=True).stdout.strip()
                    if not state or state.startswith('Z'):
                        break
                    time.sleep(0.02)
                self.assertTrue(not state or state.startswith('Z'), 'Owned descendant is still running: ' + state)
            finally:
                os.killpg(unrelated.pid, signal.SIGKILL)
                unrelated.wait()

    def test_failure_is_returned_once_without_retry_or_profile_override(self):
        with tempfile.TemporaryDirectory() as temporary:
            folder = pathlib.Path(temporary)
            launcher = folder / 'browser'
            launcher.write_text('#!/bin/bash\necho failure\necho original-stderr >&2\nexit 7\n')
            launcher.chmod(0o755)
            with mock.patch.object(chrome_capacity, 'LEASE_DIRECTORY', folder / 'leases'), \
                    mock.patch.object(chrome_process.subprocess, 'Popen', wraps=subprocess.Popen) as launch:
                with self.assertRaises(subprocess.CalledProcessError) as failure:
                    chrome_process.run_chrome([str(launcher)], profile=folder / 'profile', timeout=10)
                self.assertEqual(failure.exception.returncode, 7)
                self.assertEqual(failure.exception.stdout.strip(), 'failure')
                self.assertEqual(failure.exception.stderr.strip(), 'original-stderr')
                with self.assertRaisesRegex(ValueError, 'owned'):
                    chrome_process.run_chrome(['unused', '--user-data-dir=/unrelated'],
                                              profile=folder / 'profile', timeout=10)
                launch.assert_called_once()
