"""Public renderer selection and offline runtime integrity contracts."""
import pathlib
import unittest

from test_root_mockup_signature import CHROME


class PinnedRendererTests(unittest.TestCase):
    def test_layout_renderer_is_the_repository_pinned_shell(self):
        root = pathlib.Path(__file__).resolve().parents[2]
        self.assertEqual(CHROME, root / '.local-output/mockup-browser/157.0.8103.78'
                         / 'chrome-headless-shell-mac-arm64/chrome-headless-shell')


class OfflineIntegrityTests(unittest.TestCase):
    def setUp(self):
        import hashlib
        import tempfile
        from tools import mockup_browser
        self.runtime = mockup_browser
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.bundle = pathlib.Path(self.temporary.name) / 'bundle'
        self.bundle.mkdir()
        self.binary = self.bundle / 'shell'
        self.binary.write_bytes(b'reviewed executable')
        self.binary.chmod(0o700)
        self.notice = self.bundle / 'LICENSE'
        self.notice.write_bytes(b'reviewed notice')
        self.files = {p.name: hashlib.sha256(p.read_bytes()).hexdigest()
                      for p in (self.binary, self.notice)}

    def verify(self):
        return self.runtime.verify_bundle(self.bundle, self.files, 'shell')

    def test_complete_reviewed_files_are_accepted_without_mutation(self):
        self.assertEqual(self.verify(), self.binary)
        self.assertEqual(self.binary.read_bytes(), b'reviewed executable')
        self.assertEqual(self.notice.read_bytes(), b'reviewed notice')

    def test_modified_executable_is_rejected_and_preserved(self):
        self.binary.write_bytes(b'changed executable')
        with self.assertRaisesRegex(ValueError, 'integrity mismatch: shell'):
            self.verify()
        self.assertEqual(self.binary.read_bytes(), b'changed executable')

    def test_modified_resource_is_rejected(self):
        self.notice.write_bytes(b'changed notice')
        with self.assertRaisesRegex(ValueError, 'integrity mismatch: LICENSE'):
            self.verify()

    def test_missing_and_unexpected_files_are_rejected(self):
        self.notice.unlink()
        with self.assertRaisesRegex(ValueError, 'file inventory differs'):
            self.verify()
        self.notice.write_bytes(b'reviewed notice')
        (self.bundle / 'extra').write_text('unexpected')
        with self.assertRaisesRegex(ValueError, 'file inventory differs'):
            self.verify()

    def test_nonexecutable_binary_is_rejected_without_chmod(self):
        self.binary.chmod(0o600)
        with self.assertRaisesRegex(ValueError, 'not executable'):
            self.verify()
        self.assertEqual(self.binary.stat().st_mode & 0o777, 0o600)

    def test_resource_symlink_is_rejected_without_following_it(self):
        outside = self.bundle.parent / 'outside'
        outside.write_bytes(b'reviewed notice')
        self.notice.unlink()
        self.notice.symlink_to(outside)
        with self.assertRaisesRegex(ValueError, 'link or special file'):
            self.verify()
        self.assertEqual(outside.read_bytes(), b'reviewed notice')

    def test_bundle_symlink_is_rejected(self):
        link = self.bundle.parent / 'link'
        link.symlink_to(self.bundle, target_is_directory=True)
        with self.assertRaisesRegex(ValueError, 'unsafe browser bundle'):
            self.runtime.verify_bundle(link, self.files, 'shell')

    def test_absent_cache_fails_offline_with_setup_instructions(self):
        empty_repository = self.bundle.parent / 'empty-repository'
        empty_repository.mkdir()
        with self.assertRaisesRegex(ValueError, 'python3 tools/mockup_browser.py install'):
            self.runtime.verify_runtime(empty_repository)
        self.assertEqual(list(empty_repository.iterdir()), [])

    def test_reviewed_archive_bytes_pass_integrity_check(self):
        import hashlib
        archive = self.bundle.parent / 'archive'
        archive.write_bytes(b'reviewed artifact')
        self.runtime.verify_archive(archive, 17, hashlib.sha256(b'reviewed artifact').hexdigest())
        self.assertEqual(archive.read_bytes(), b'reviewed artifact')

    def test_truncated_or_substituted_archive_is_rejected_without_mutation(self):
        import hashlib
        archive = self.bundle.parent / 'archive'
        archive.write_bytes(b'changed artifact!')
        with self.assertRaisesRegex(ValueError, 'size differs'):
            self.runtime.verify_archive(archive, 18, hashlib.sha256(b'reviewed artifact').hexdigest())
        with self.assertRaisesRegex(ValueError, 'SHA-256 differs'):
            self.runtime.verify_archive(archive, 17, hashlib.sha256(b'reviewed artifact').hexdigest())
        self.assertEqual(archive.read_bytes(), b'changed artifact!')


class ExclusivePublicationTests(unittest.TestCase):
    def setUp(self):
        import tempfile
        from tools import mockup_browser
        self.runtime = mockup_browser
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        root = pathlib.Path(self.temporary.name)
        self.staged = root / 'staged'
        self.staged.mkdir()
        (self.staged / 'payload').write_bytes(b'complete verified runtime')
        self.target = root / 'target'

    def test_complete_directory_is_published_as_one_move(self):
        self.runtime.publish_runtime(self.staged, self.target)
        self.assertFalse(self.staged.exists())
        self.assertEqual((self.target / 'payload').read_bytes(), b'complete verified runtime')

    def test_existing_contents_and_staged_files_are_preserved(self):
        self.target.mkdir()
        (self.target / 'user-file').write_bytes(b'keep this')
        with self.assertRaises(FileExistsError):
            self.runtime.publish_runtime(self.staged, self.target)
        self.assertEqual((self.target / 'user-file').read_bytes(), b'keep this')
        self.assertEqual((self.staged / 'payload').read_bytes(), b'complete verified runtime')

    def test_empty_target_created_after_a_stale_existence_check_is_not_replaced(self):
        from unittest import mock
        self.target.mkdir()
        original_inode = self.target.stat().st_ino
        rejected = False
        # Model the stale preflight result; the competing target is a real directory.
        with mock.patch.object(pathlib.Path, 'exists', return_value=False):
            try:
                self.runtime.publish_runtime(self.staged, self.target)
            except FileExistsError:
                rejected = True
        self.assertEqual(self.target.stat().st_ino, original_inode,
                         'Publishing must not replace the competing empty directory.')
        self.assertTrue(rejected)
        self.assertEqual((self.staged / 'payload').read_bytes(), b'complete verified runtime')


class FocusedEntryIntegrityTests(unittest.TestCase):
    def setUp(self):
        import shutil
        import tempfile
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.repo = pathlib.Path(self.temporary.name)
        source = pathlib.Path(__file__).resolve().parents[2]
        for relative in ['tools/mockup_browser.py', 'tools/mockup-browser.json', 'tools/visual_tell_gate.py',
                         'tools/tests/test_root_mockup_signature.py',
                         'tools/tests/chrome_process.py', 'tools/tests/chrome_capacity.py',
                         'docs/design/color-tokens.json']:
            destination = self.repo / relative
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(source / relative, destination)

    def probe(self):
        import os
        import subprocess
        import sys
        environment = {**os.environ, 'PYTHONPATH': str(self.repo / 'tools/tests')}
        return subprocess.run([sys.executable, '-c', 'import test_root_mockup_signature'],
                              cwd=self.repo, env=environment, capture_output=True, text=True, timeout=10)

    def test_focused_entry_rejects_missing_setup_without_creating_a_cache(self):
        result = self.probe()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('Run python3 tools/mockup_browser.py install', result.stderr)
        self.assertFalse((self.repo / '.local-output').exists())

    def test_focused_entry_rejects_changed_files_before_browser_dispatch(self):
        import hashlib
        import json
        pin_path = self.repo / 'tools/mockup-browser.json'
        pin = json.loads(pin_path.read_text())
        # A small, isolated integrity fixture; no browser execution is claimed.
        pin.update(bundle='bundle', executable='shell',
                   files={'shell': hashlib.sha256(b'reviewed executable').hexdigest()})
        pin_path.write_text(json.dumps(pin))
        cache = self.repo / '.local-output/mockup-browser'
        cache.mkdir(parents=True, mode=0o700)
        bundle = cache / pin['version'] / pin['bundle']
        bundle.mkdir(parents=True)
        shell = bundle / 'shell'
        shell.write_bytes(b'changed executable')
        shell.chmod(0o700)
        result = self.probe()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('Browser integrity mismatch: shell', result.stderr)
        self.assertEqual(shell.read_bytes(), b'changed executable')
