"""Public Git storage and offline artwork gallery contracts."""
import os
from pathlib import Path
import subprocess
import unittest

ROOT = Path(__file__).resolve().parents[2]


class ArtworkStorageTests(unittest.TestCase):
    def test_graphics_and_artwork_archives_use_lfs(self):
        paths = ['artwork/new.png', 'nested/photo.JPG', 'Sources/icon.svg',
                 'SnapshotTests/baseline.png', 'artwork/nested/bundle.zip']
        result = subprocess.run(['git', 'check-attr', 'filter', '--', *paths],
                                cwd=ROOT, capture_output=True, text=True, check=True)
        self.assertEqual([line.rsplit(': ', 1)[1] for line in result.stdout.splitlines()],
                         ['lfs'] * len(paths))

    def test_metadata_remains_git_text(self):
        paths = ['artwork/index.html', 'artwork/manifest.json', 'artwork/build.py',
                 'artwork/README.md', 'dependencies.zip']
        result = subprocess.run(['git', 'check-attr', 'filter', '--', *paths],
                                cwd=ROOT, capture_output=True, text=True, check=True)
        self.assertNotIn(': lfs', result.stdout)

    def test_galleries_do_not_embed_image_payloads(self):
        files = subprocess.check_output(['git', 'ls-files', '-z', 'artwork',
                                         'docs/brand-research'], cwd=ROOT).decode().split('\0')
        embedded = [name for name in files if name.endswith('.html')
                    and 'data:image/' in (ROOT / name).read_text()]
        self.assertEqual(embedded, [])


    def test_archive_indexes_match_retained_files(self):
        import hashlib
        import json
        studies = ROOT / 'artwork/veyrandi-norn/studies'
        for entry in json.loads((studies / 'archive-index.json').read_text()):
            path = studies / entry['file']
            with self.subTest(path=entry['file']):
                self.assertTrue(path.is_file(), 'Inventory must name a retained file')
                raw = path.read_bytes()
                self.assertEqual(len(raw), entry['bytes'])
                self.assertEqual(hashlib.sha256(raw).hexdigest(), entry['sha256'])
        norn = studies.parent
        for entry in json.loads((norn / 'history/index.json').read_text()):
            raw = (norn / entry['file']).read_bytes()
            self.assertEqual(hashlib.sha256(raw).hexdigest(), entry['archived_sha256'])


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
        return subprocess.run([sys.executable, str(ROOT / 'tools/verify-artwork-lfs.py'),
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

    def test_gallery_pointers_fail_in_the_index_and_working_tree(self):
        gallery = self.repo / 'artwork/index.html'
        gallery.parent.mkdir()
        pointer = self.git('show', ':image.png')
        gallery.write_bytes(pointer)
        self.git('add', 'artwork/index.html')
        result = self.verify()
        self.assertEqual(result.returncode, 1)
        self.assertIn('gallery index contains an LFS pointer', result.stderr)
        gallery.write_text('<!doctype html><title>Gallery</title>')
        self.assertIn('gallery index contains an LFS pointer', self.verify().stderr)
        self.git('add', 'artwork/index.html')
        self.assertEqual(self.verify().returncode, 0)
        gallery.write_bytes(pointer)
        self.assertIn('unresolved gallery LFS pointer', self.verify().stderr)

    def test_missing_and_changed_files_fail(self):
        path = self.repo / 'image.png'
        path.unlink()
        self.assertIn('missing regular artwork file', self.verify().stderr)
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
        self.git('commit', '-qm', 'test: store synthetic artwork')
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
