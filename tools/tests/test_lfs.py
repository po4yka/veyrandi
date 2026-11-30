"""Public Git storage contracts for graphics."""
import os
from pathlib import Path
import subprocess
import unittest

ROOT = Path(__file__).resolve().parents[2]


class GraphicsStorageTests(unittest.TestCase):
    def test_graphics_use_lfs(self):
        paths = ['new.png', 'nested/photo.JPG', 'Sources/icon.svg', 'SnapshotTests/baseline.png']
        result = subprocess.run(['git', 'check-attr', 'filter', '--', *paths],
                                cwd=ROOT, capture_output=True, text=True, check=True)
        self.assertEqual([line.rsplit(': ', 1)[1] for line in result.stdout.splitlines()],
                         ['lfs'] * len(paths))

    def test_metadata_remains_git_text(self):
        paths = ['index.html', 'manifest.json', 'build.py', 'README.md', 'dependencies.zip']
        result = subprocess.run(['git', 'check-attr', 'filter', '--', *paths],
                                cwd=ROOT, capture_output=True, text=True, check=True)
        self.assertNotIn(': lfs', result.stdout)


class HydrationTests(unittest.TestCase):
    def setUp(self):
        import tempfile
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name)
        self.repo = self.root / 'source'
        self.repo.mkdir()
        self.git('init', '-q')
        self.git('config', 'user.name', 'Storage Test')
        self.git('config', 'user.email', 'storage@example.invalid')
        self.git('config', 'commit.gpgsign', 'false')
        self.git('lfs', 'install', '--local')
        (self.repo / '.gitattributes').write_text('*.png filter=lfs diff=lfs merge=lfs -text\n')
        # Synthetic bytes exercise transfer identity; no image-rendering claim.
        self.original = b'\x89PNG\r\n\x1a\n' + bytes(range(256)) * 8
        (self.repo / 'image.png').write_bytes(self.original)
        self.git('add', '.gitattributes', 'image.png')

    def git(self, *args):
        return subprocess.check_output(['git', '-C', str(self.repo), *args], stderr=subprocess.STDOUT)

    def verify(self, root=None):
        import sys
        return subprocess.run([sys.executable, str(ROOT / 'tools/verify-lfs.py'),
                               '--repo', str(root or self.repo)], capture_output=True, text=True)

    def test_hydrated_staged_asset_passes(self):
        result = self.verify()
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_unresolved_pointer_fails_with_recovery(self):
        (self.repo / 'image.png').write_bytes(self.git('show', ':image.png'))
        result = self.verify()
        self.assertEqual(result.returncode, 1)
        self.assertIn('image.png: unresolved LFS pointer', result.stderr)
        self.assertIn('git lfs pull', result.stderr)

    def test_missing_and_changed_files_fail(self):
        path = self.repo / 'image.png'
        path.unlink()
        self.assertIn('missing regular graphic file', self.verify().stderr)
        path.write_bytes(self.original[:-1] + b'!')
        self.assertIn('working bytes differ', self.verify().stderr)

    def test_assume_unchanged_cannot_hide_changed_bytes(self):
        self.git('update-index', '--assume-unchanged', 'image.png')
        (self.repo / 'image.png').write_bytes(self.original[:-1] + b'!')
        self.assertIn('must not be marked assume-unchanged', self.verify().stderr)

    def test_skip_worktree_cannot_hide_changed_bytes(self):
        self.git('update-index', '--skip-worktree', 'image.png')
        (self.repo / 'image.png').write_bytes(self.original[:-1] + b'!')
        self.assertIn('must not be marked assume-unchanged or skip-worktree', self.verify().stderr)

    def test_user_stat_settings_cannot_hide_changed_bytes(self):
        self.git('config', 'core.checkStat', 'minimal')
        self.git('config', 'core.trustctime', 'false')
        path = self.repo / 'image.png'
        stat = path.stat()
        path.write_bytes(self.original[:-1] + b'!')
        os.utime(path, ns=(stat.st_atime_ns, stat.st_mtime_ns))
        self.assertIn('working bytes differ', self.verify().stderr)

    def test_raw_index_and_attribute_override_fail(self):
        (self.repo / 'raw.png').write_bytes(self.original)
        oid = subprocess.check_output(['git', '-C', str(self.repo), 'hash-object', '-w', '--stdin'], input=self.original).decode().strip()
        self.git('update-index', '--add', '--cacheinfo', f'100644,{oid},raw.png')
        self.assertIn('index contains raw media', self.verify().stderr)
        (self.repo / '.gitattributes').write_text('*.png -filter\n')
        self.assertIn('incorrect working filter attribute', self.verify().stderr)

    def test_unstaged_attributes_cannot_mask_broken_committed_rules(self):
        attributes = self.repo / '.gitattributes'
        expected = attributes.read_text()
        attributes.write_text('')
        self.git('add', '.gitattributes')
        attributes.write_text(expected)
        result = self.verify()
        self.assertEqual(result.returncode, 1)
        self.assertIn('staged filter attribute', result.stderr)

    def test_noncanonical_pointer_fails(self):
        import hashlib
        pointer = ('version https://git-lfs.github.com/spec/v1\n'
                   f'oid sha256:{hashlib.sha256(self.original).hexdigest()}\n'
                   f'size 0{len(self.original)}\n').encode()
        oid = subprocess.check_output(['git', '-C', str(self.repo), 'hash-object', '-w', '--stdin'], input=pointer).decode().strip()
        self.git('update-index', '--cacheinfo', f'100644,{oid},image.png')
        self.assertIn('canonical LFS pointer', self.verify().stderr)

    def test_local_clone_downloads_actual_lfs_objects(self):
        import os
        self.git('commit', '-qm', 'test: store synthetic graphic')
        remote = self.root / 'remote.git'
        subprocess.run(['git', 'init', '--bare', '-q', str(remote)], check=True)
        self.git('remote', 'add', 'origin', str(remote))
        self.git('push', '-q', 'origin', 'HEAD')
        clone = self.root / 'clone'
        subprocess.run(['git', 'clone', '-q', '--no-local', str(remote), str(clone)],
                       env={**os.environ, 'GIT_LFS_SKIP_SMUDGE': '1'}, check=True)
        self.assertIn('unresolved LFS pointer', self.verify(clone).stderr)
        subprocess.run(['git', '-C', str(clone), 'lfs', 'pull'], check=True, capture_output=True)
        self.assertEqual((clone / 'image.png').read_bytes(), self.original)
        result = self.verify(clone)
        self.assertEqual(result.returncode, 0, result.stderr)
        subprocess.run(['git', '-C', str(clone), 'lfs', 'fsck'], check=True, capture_output=True)
