"""Real independent helper processes must share the browser render ceiling."""
import json
import os
import pathlib
import signal
import subprocess
import sys
import tempfile
import time
import unittest
import fcntl
import threading
from unittest import mock

import chrome_capacity
import chrome_process

ROOT = pathlib.Path(__file__).resolve().parents[2]

BROWSER = '''#!/usr/bin/env python3
import fcntl, json, pathlib, sys, time
counter = pathlib.Path(sys.argv[-1])
profile = pathlib.Path(next(x.split('=', 1)[1] for x in sys.argv if x.startswith('--user-data-dir=')))
profile.mkdir(parents=True)
(profile / 'owned').write_text('render')
def update(delta):
    with counter.open('r+') as stream:
        fcntl.flock(stream, fcntl.LOCK_EX)
        value = json.load(stream)
        value['active'] += delta
        value['maximum'] = max(value['maximum'], value['active'])
        if delta > 0: value['profiles'].append(str(profile))
        stream.seek(0); json.dump(value, stream); stream.truncate()
update(1)
try: time.sleep(0.4)
finally: update(-1)
'''

WORKER = '''import importlib.util, pathlib, sys, time
sys.path.insert(0, sys.argv[1])
import chrome_process
if importlib.util.find_spec('chrome_capacity'):
    import chrome_capacity
    chrome_capacity.LEASE_DIRECTORY = pathlib.Path(sys.argv[4])
pathlib.Path(sys.argv[7]).touch()
deadline = time.monotonic() + 10
while not pathlib.Path(sys.argv[5]).exists():
    if time.monotonic() >= deadline: raise TimeoutError('Test start barrier')
    time.sleep(0.005)
chrome_process.run_chrome([sys.argv[2], sys.argv[3]], profile=sys.argv[6], timeout=5)
'''


class ChromeCapacityTests(unittest.TestCase):
    def test_independent_helper_processes_share_four_render_slots(self):
        with tempfile.TemporaryDirectory() as directory:
            folder = pathlib.Path(directory)
            counter = folder / 'counter.json'
            counter.write_text(json.dumps({'active': 0, 'maximum': 0, 'profiles': []}))
            browser = folder / 'browser'; browser.write_text(BROWSER); browser.chmod(0o755)
            worker = folder / 'worker.py'; worker.write_text(WORKER)
            unrelated = folder / 'unrelated-profile'; unrelated.mkdir()
            marker = unrelated / 'keep'; marker.write_text('unchanged')
            start = folder / 'start'
            processes = []
            try:
                for index in range(8):
                    processes.append(subprocess.Popen(
                        [sys.executable, str(worker), str(ROOT / 'tools/tests'), str(browser), str(counter),
                         str(folder / 'leases'), str(start), str(folder / f'profile-{index}'),
                         str(folder / f'ready-{index}')],
                        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, start_new_session=True))
                deadline = time.monotonic() + 10
                while len(list(folder.glob('ready-*'))) < 8 and time.monotonic() < deadline:
                    time.sleep(0.01)
                self.assertEqual(len(list(folder.glob('ready-*'))), 8)
                start.touch()
                outcomes = []
                for process in processes:
                    output, error = process.communicate(timeout=10)
                    outcomes.append((process.returncode, output + error))
                self.assertTrue(all(code == 0 for code, _ in outcomes), outcomes)
                value = json.loads(counter.read_text())
                print(f'Independent helper processes:8; observed render peak:{value["maximum"]}; '
                      f'active after completion:{value["active"]}')
                self.assertLessEqual(value['maximum'], 4, value)
                self.assertGreater(value['maximum'], 1, 'The lease must retain parallel render capacity.')
                self.assertEqual(value['active'], 0)
                self.assertEqual(len(set(value['profiles'])), 8, 'One distinct launch per original helper call.')
                self.assertEqual(marker.read_text(), 'unchanged')
            finally:
                for process in processes:
                    if process.poll() is None:
                        os.killpg(process.pid, signal.SIGKILL)
                    process.communicate(timeout=3)


class ChromeCapacityRecoveryTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.folder = pathlib.Path(self.temporary.name)
        self.leases = self.folder / 'leases'
        self.patch = mock.patch.object(chrome_capacity, 'LEASE_DIRECTORY', self.leases)
        self.patch.start()
        self.addCleanup(self.patch.stop)
        self.addCleanup(self.temporary.cleanup)

    def hold_slots(self):
        self.leases.mkdir(mode=0o700, exist_ok=True)
        slots = []
        for index in range(4):
            descriptor = os.open(self.leases / f'slot-{index}.lock', os.O_CREAT | os.O_RDWR, 0o600)
            fcntl.flock(descriptor, fcntl.LOCK_EX | fcntl.LOCK_NB)
            slots.append(descriptor)
        return slots

    def assert_slots_free(self):
        slots = self.hold_slots()
        for descriptor in slots:
            os.close(descriptor)

    def executable(self, body):
        executable = self.folder / 'browser'
        executable.write_text('#!/bin/sh\n' + body + '\n')
        executable.chmod(0o755)
        return str(executable)

    def test_capacity_wait_uses_original_deadline_without_launching(self):
        slots = self.hold_slots()
        try:
            with mock.patch.object(chrome_process.subprocess, 'Popen') as launch:
                with self.assertRaises(chrome_capacity.RenderCapacityTimeout) as error:
                    chrome_process.run_chrome(['unused'], profile=self.folder / 'profile', timeout=0.08)
                launch.assert_not_called()
                self.assertEqual(error.exception.timeout, 0.08)
                self.assertIn('capacity wait', str(error.exception))
        finally:
            for descriptor in slots:
                os.close(descriptor)
        self.assert_slots_free()

    def test_initialization_wait_also_uses_the_original_deadline(self):
        self.leases.mkdir(mode=0o700)
        directory = os.open(self.leases, os.O_RDONLY | os.O_DIRECTORY)
        fcntl.flock(directory, fcntl.LOCK_EX | fcntl.LOCK_NB)
        try:
            with mock.patch.object(chrome_process.subprocess, 'Popen') as launch:
                with self.assertRaises(chrome_capacity.RenderCapacityTimeout):
                    chrome_process.run_chrome(['unused'], profile=self.folder / 'profile', timeout=0.08)
                launch.assert_not_called()
        finally:
            os.close(directory)
        self.assert_slots_free()

    def test_completed_launches_keep_the_original_slot_inodes(self):
        command = [self.executable('exit 0')]
        chrome_process.run_chrome(command, profile=self.folder / 'profile-1', timeout=3)
        original = {p.name: p.stat().st_ino for p in self.leases.iterdir()}
        self.assertEqual(len(original), 4)
        chrome_process.run_chrome(command, profile=self.folder / 'profile-2', timeout=3)
        self.assertEqual({p.name: p.stat().st_ino for p in self.leases.iterdir()}, original)

    def test_browser_receives_only_budget_remaining_after_lease_wait(self):
        real_launch = subprocess.Popen
        real_monotonic = time.monotonic
        for spawn_delay in (0, 0.35):
            with self.subTest(spawn_delay=spawn_delay):
                slots = self.hold_slots()
                elapsed = [0.0]
                children = []
                release_errors = []
                fixture_deadline = real_monotonic() + 3

                def fixture_clock():
                    if release_errors:
                        raise AssertionError('Lease release thread failed.') from release_errors[0]
                    if real_monotonic() >= fixture_deadline:
                        raise TimeoutError('Remaining-budget fixture exceeded its real-time watchdog.')
                    return elapsed[0]

                def release_slot():
                    try:
                        time.sleep(0.1)
                        elapsed[0] = 0.1
                        fcntl.flock(slots[0], fcntl.LOCK_UN)
                    except BaseException as error:
                        release_errors.append(error)

                def launch(*arguments, **options):
                    child = real_launch(*arguments, **options)
                    children.append(child)
                    if spawn_delay:
                        time.sleep(spawn_delay)
                    return child

                release = threading.Thread(target=release_slot)
                try:
                    # Real contention and children retain their lifetime checks. Only
                    # deadline arithmetic uses a clock independent of host scheduling.
                    with mock.patch.object(chrome_process.time, 'monotonic', side_effect=fixture_clock), \
                            mock.patch.object(chrome_process.subprocess, 'Popen', side_effect=launch) as launched:
                        release.start()
                        with self.assertRaises(subprocess.TimeoutExpired) as error:
                            chrome_process.run_chrome([self.executable('exec sleep 60')],
                                                      profile=self.folder / 'profile', timeout=0.3)
                        self.assertGreater(error.exception.timeout, 0)
                        self.assertLess(error.exception.timeout, 0.25,
                                        'Lease waiting must consume the original browser budget.')
                        self.assertAlmostEqual(error.exception.timeout, 0.2)
                        launched.assert_called_once()
                    self.assertEqual(len(children), 1)
                    self.assertIsNotNone(children[0].poll())
                    self.assertTrue(children[0].stdout.closed)
                    self.assertTrue(children[0].stderr.closed)
                finally:
                    if release.ident is not None:
                        release.join(timeout=3)
                    for child in children:
                        if child.poll() is None:
                            child.kill()
                        child.wait(timeout=3)
                        for pipe in (child.stdout, child.stderr):
                            if pipe is not None:
                                pipe.close()
                    for descriptor in slots:
                        os.close(descriptor)
                    self.assertFalse(release.is_alive(), 'Lease release thread must finish.')
                    if release_errors:
                        raise AssertionError('Lease release thread failed.') from release_errors[0]
                self.assert_slots_free()

    def test_success_failure_timeout_and_spawn_error_release_every_slot(self):
        for outcome in ['success', 'failure', 'timeout', 'spawn error']:
            with self.subTest(outcome=outcome):
                command = ['controlled-browser']
                process = mock.Mock(pid=54321, returncode=7 if outcome == 'failure' else 0)
                process.communicate.return_value = ('original output', 'original error')
                timeout = subprocess.TimeoutExpired(command, 0.1)
                spawn_error = FileNotFoundError('controlled missing browser')
                if outcome == 'timeout':
                    process.communicate.side_effect = timeout
                with mock.patch.object(chrome_process.time, 'monotonic', return_value=0), \
                        mock.patch.object(chrome_process.subprocess, 'Popen', return_value=process) as launch, \
                        mock.patch.object(chrome_process.os, 'killpg') as cleanup:
                    if outcome == 'spawn error':
                        launch.side_effect = spawn_error
                        with self.assertRaises(FileNotFoundError) as error:
                            chrome_process.run_chrome(command, profile=self.folder / 'profile', timeout=0.1)
                        self.assertIs(error.exception, spawn_error)
                        process.communicate.assert_not_called()
                        cleanup.assert_not_called()
                    elif outcome == 'timeout':
                        with self.assertRaises(subprocess.TimeoutExpired) as error:
                            chrome_process.run_chrome(command, profile=self.folder / 'profile', timeout=0.1)
                        self.assertIs(error.exception, timeout)
                    elif outcome == 'failure':
                        with self.assertRaises(subprocess.CalledProcessError) as error:
                            chrome_process.run_chrome(command, profile=self.folder / 'profile', timeout=0.1)
                        self.assertEqual(error.exception.returncode, 7)
                        self.assertEqual(error.exception.stdout, 'original output')
                        self.assertEqual(error.exception.stderr, 'original error')
                    else:
                        result = chrome_process.run_chrome(command, profile=self.folder / 'profile', timeout=0.1)
                        self.assertEqual((result.returncode, result.stdout, result.stderr),
                                         (0, 'original output', 'original error'))
                    launch.assert_called_once()
                    if outcome != 'spawn error':
                        process.communicate.assert_called_once_with(timeout=0.1)
                        cleanup.assert_called_once_with(process.pid, signal.SIGKILL)
                        process.wait.assert_called_once()
                self.assert_slots_free()

    def test_denied_group_cleanup_releases_the_lease_without_hiding_failure(self):
        with mock.patch.object(chrome_process.os, 'killpg', side_effect=PermissionError('group denied')):
            with self.assertRaises(PermissionError):
                chrome_process.run_chrome([self.executable('exit 0')],
                                          profile=self.folder / 'profile', timeout=3)
        self.assert_slots_free()

    def test_symlink_directory_is_not_followed(self):
        unrelated = self.folder / 'unrelated'; unrelated.mkdir()
        marker = unrelated / 'keep'; marker.write_text('unchanged')
        self.leases.symlink_to(unrelated, target_is_directory=True)
        with mock.patch.object(chrome_process.subprocess, 'Popen') as launch:
            with self.assertRaises(OSError):
                chrome_process.run_chrome(['unused'], profile=self.folder / 'profile', timeout=1)
            launch.assert_not_called()
        self.assertEqual(list(unrelated.iterdir()), [marker])
        self.assertEqual(marker.read_text(), 'unchanged')

    def test_symlink_and_hardlinked_slots_are_not_modified(self):
        self.leases.mkdir(mode=0o700)
        original = self.folder / 'keep'; original.write_text('unchanged'); original.chmod(0o600)
        slot = self.leases / 'slot-0.lock'
        for kind in ['symlink', 'hardlink']:
            with self.subTest(kind=kind):
                if kind == 'symlink': slot.symlink_to(original)
                else: os.link(original, slot)
                with self.assertRaises(OSError):
                    chrome_process.run_chrome(['unused'], profile=self.folder / 'profile', timeout=1)
                self.assertEqual(original.read_text(), 'unchanged')
                slot.unlink()

    def test_public_or_foreign_owned_directory_is_refused(self):
        self.leases.mkdir(mode=0o755)
        self.leases.chmod(0o755)
        with self.assertRaises(PermissionError):
            chrome_process.run_chrome(['unused'], profile=self.folder / 'profile', timeout=1)
        self.assertEqual(self.leases.stat().st_mode & 0o777, 0o755)
        self.leases.chmod(0o700)
        uid = os.getuid()
        with mock.patch.object(chrome_capacity.os, 'getuid', return_value=uid + 1):
            with self.assertRaises(PermissionError):
                chrome_process.run_chrome(['unused'], profile=self.folder / 'profile', timeout=1)
        self.assertEqual(list(self.leases.iterdir()), [])
