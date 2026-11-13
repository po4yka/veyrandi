"""Exercise the public native icon verifier using real PNG and ZIP fixtures."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import struct
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch
import zipfile
import zlib

CLI = Path(__file__).resolve().parents[1] / 'verify-native-icons.py'
APPEARANCES = ['Default', 'Dark', 'ClearLight', 'ClearDark', 'TintedLight', 'TintedDark']


def png(width, height, pixels, *, channels=4, depth=8, filter_kind=0):
    """Write a real non-interlaced image, including all five PNG filters."""
    def chunk(kind, body):
        return struct.pack('>I', len(body)) + kind + body + struct.pack('>I', zlib.crc32(kind + body))
    stride = width * channels * (depth // 8)
    bpp = channels * (depth // 8)
    raw = bytearray()
    previous = bytes(stride)
    for y in range(height):
        row = pixels[y * stride:(y + 1) * stride]
        if filter_kind == 0:
            raw.extend(b"\x00" + row)
            previous = row
            continue
        filtered = bytearray(row)
        for x, value in enumerate(row):
            left = row[x - bpp] if x >= bpp else 0
            up = previous[x]
            upper_left = previous[x - bpp] if x >= bpp else 0
            p = left + up - upper_left
            distances = [abs(p - left), abs(p - up), abs(p - upper_left)]
            predictor = [0, left, up, (left + up) // 2,
                         [left, up, upper_left][distances.index(min(distances))]][filter_kind]
            filtered[x] = (value - predictor) & 255
        raw.extend(bytes([filter_kind]) + filtered)
        previous = row
    color = {1: 0, 3: 2, 4: 6}[channels]
    return (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', width, height, depth, color, 0, 0, 0))
            + chunk(b'IDAT', zlib.compress(raw)) + chunk(b'IEND', b''))


class NativeIconVerificationTests(unittest.TestCase):
    def setUp(self):
        scratch = tempfile.TemporaryDirectory(prefix='veyrandi-native-icons-')
        self.addCleanup(scratch.cleanup)
        self.repo = Path(scratch.name)
        self.root = self.repo / 'artwork/ios-app-icons/semantic'
        self.root.mkdir(parents=True)
        self.source_pixels = bytes([10, 20, 30, 255, 40, 50, 60, 128, 0, 0, 0, 0, 0, 0, 0, 0,
                                   0, 0, 0, 0, 0, 0, 0, 0, 70, 80, 90, 255, 100, 110, 120, 1])
        source = '../original.png'
        self.put(source, png(4, 2, self.source_pixels))
        layers = []
        for number, active in enumerate(({0, 1}, {6, 7})):
            pixels = b''.join(self.source_pixels[i * 4:i * 4 + 4] if i in active else bytes(4) for i in range(8))
            mono = b''.join(bytes([150, 150, 150, pixels[i * 4 + 3]]) for i in range(8))
            prefix = f'norn-04/layers/{number}'
            self.put(prefix + '.png', png(4, 2, pixels, filter_kind=number + 1))
            self.put(prefix + '-mono.png', png(4, 2, mono, filter_kind=number + 3))
            self.put(prefix + '-mask.png', png(4, 2, bytes(255 if i in active else 0 for i in range(8)), channels=1))
            layer = {'name': str(number), 'pixels': len(active), 'png': prefix + '.png',
                     'mono': prefix + '-mono.png', 'mask': prefix + '-mask.png'}
            for field in ('png', 'mono', 'mask'):
                layer[field + '_sha256'] = self.sha(layer[field])
            layers.append(layer)
        self.item = {'key': 'norn-04', 'source': source, 'source_sha256': self.sha(source),
                     'native': 'norn-04/VeyrandiNorn04.icon', 'download': 'norn-04/VeyrandiNorn04.icon.zip',
                     'metadata': 'norn-04/materials.json', 'layers': layers, 'exports': {},
                     'native_layers': 4, 'native_groups': 1}
        doc = self.root / self.item['native']
        refs = []
        for layer in layers:
            for field in ('png', 'mono'):
                name = Path(layer[field]).name
                self.put(self.item['native'] + '/Assets/' + name, (self.root / layer[field]).read_bytes())
                refs.append({'image-name': name})
        self.put(self.item['native'] + '/icon.json', json.dumps({'groups': [{'layers': refs}], 'supported-platforms': {'squares': ['iOS']}}).encode())
        # Real 1024x1024 16-bit PNG; each channel's low byte is deliberately nonzero.
        export = png(1024, 1024, bytes([20, 1, 30, 2, 40, 3, 255, 255]) * 1024 * 1024, depth=16)
        for generation in ('26', '27'):
            self.item['exports'][generation] = {}
            for appearance in APPEARANCES:
                name = f'norn-04/native-{generation}/{appearance}.png'
                self.put(name, export)
                self.item['exports'][generation][appearance] = name
        self.meta = dict(self.item)
        self.meta['native_document_sha256'] = {str(p.relative_to(doc)): hashlib.sha256(p.read_bytes()).hexdigest()
                                                for p in doc.rglob('*') if p.is_file()}
        self.meta['native_export_sha256'] = {g + '/' + a: self.sha(p)
                                            for g, styles in self.item['exports'].items() for a, p in styles.items()}
        self.manifest = {'designs': 1, 'semantic_layers': 2, 'native_exports': 12,
                         'appearances': APPEARANCES, 'checks': {'native_generations': [26, 27], 'source_size_pixels': [4, 2]}, 'items': [self.item]}
        primary = self.repo / 'App/VeyrandiNorn04.icon'
        primary.parent.mkdir()
        shutil.copytree(doc, primary)
        self.put('simulator-review/home.png', png(4, 2, self.source_pixels))
        self.put('simulator-review/crop.png', png(2, 1, self.source_pixels[:8]))
        self.capture = {'primary_document': '../../../../App/VeyrandiNorn04.icon', 'verified_appearance_captures': 1,
                        'cases': [{'screenshot': 'home.png', 'screenshot_sha256': self.sha('simulator-review/home.png'),
                                   'crop': 'crop.png', 'crop_sha256': self.sha('simulator-review/crop.png'), 'crop_box_pixels': [0, 0, 2, 1], 'crop_resampled': False}]}
        self.save()

    def put(self, name, data):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)

    def sha(self, name):
        return hashlib.sha256((self.root / name).read_bytes()).hexdigest()

    def save(self):
        self.put('manifest.json', json.dumps(self.manifest).encode())
        self.put(self.item['metadata'], json.dumps(self.meta).encode())
        self.put('simulator-review/manifest.json', json.dumps(self.capture).encode())
        doc = self.root / self.item['native']
        with zipfile.ZipFile(self.root / self.item['download'], 'w') as archive:
            for path in doc.rglob('*'):
                if path.is_file():
                    archive.write(path, str(path.relative_to(doc.parent)))
            archive.write(self.root / self.item['metadata'], 'materials.json')
        with zipfile.ZipFile(self.root / 'all-native-icons.zip', 'w') as archive:
            archive.write(self.root / 'manifest.json', 'manifest.json')
            for path in doc.rglob('*'):
                if path.is_file():
                    archive.write(path, str(path.relative_to(self.root)))

    def run_cli(self, *options, timeout=None):
        return subprocess.run([sys.executable, str(CLI), '--repo', str(self.repo), *options],
                              env=self.fixture_env(), capture_output=True, text=True, timeout=timeout)

    def reject(self, expected, *options):
        result = self.run_cli(*options)
        self.assertEqual(result.returncode, 1, result.stderr)
        self.assertIn(expected, result.stderr)
        self.assertNotIn('Traceback', result.stderr)

    def test_valid_collection_assembles_antialiased_pixels_and_all_png_filters(self):
        result = self.run_cli()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('1 exact source assemblies', result.stdout)
        self.assertIn('12 native exports', result.stdout)

    def test_refreshed_color_hash_cannot_hide_pixel_drift(self):
        layer = self.item['layers'][0]
        pixels = bytearray(self.source_pixels[:8] + bytes(24))
        pixels[0] += 1
        self.put(layer['png'], png(4, 2, pixels))
        layer['png_sha256'] = self.sha(layer['png'])
        self.save()
        self.reject('assembly pixel mismatch')

    def test_a_passing_run_reuses_pixels_only_for_the_same_manifests(self):
        self.assertEqual(self.run_cli().returncode, 0)
        again = self.run_cli()
        self.assertEqual(again.returncode, 0, again.stderr)
        self.assertIn('pixels match the last pass', again.stdout)
        self.test_refreshed_color_hash_cannot_hide_pixel_drift()

    def test_overlapping_layers_are_rejected_even_with_consistent_masks(self):
        second = self.item['layers'][1]
        pixels = self.source_pixels[:8] + bytes(16) + self.source_pixels[24:]
        self.put(second['png'], png(4, 2, pixels))
        mono = b''.join(bytes([150, 150, 150, pixels[i * 4 + 3]]) for i in range(8))
        self.put(second['mono'], png(4, 2, mono))
        self.put(second['mask'], png(4, 2, bytes(255 if i in (0, 1, 6, 7) else 0 for i in range(8)), channels=1))
        for field in ('png', 'mono', 'mask'):
            second[field + '_sha256'] = self.sha(second[field])
        second['pixels'] = 4
        self.save()
        self.reject('overlapping semantic layers')

    def test_missing_visible_source_pixels_are_rejected(self):
        self.source_pixels = self.source_pixels[:8] + bytes([1, 2, 3, 255]) + self.source_pixels[12:]
        self.put(self.item['source'], png(4, 2, self.source_pixels))
        self.item['source_sha256'] = self.sha(self.item['source'])
        self.meta['source_sha256'] = self.item['source_sha256']
        self.save()
        self.reject('assembly gap or extra pixels')

    def test_refreshed_hash_cannot_hide_mono_alpha_drift(self):
        layer = self.item['layers'][0]
        self.put(layer['mono'], png(4, 2, bytes([150, 150, 150, 255]) * 8))
        layer['mono_sha256'] = self.sha(layer['mono'])
        self.save()
        self.reject('Mono alpha mismatch')

    def test_refreshed_hash_cannot_hide_mask_drift(self):
        layer = self.item['layers'][0]
        self.put(layer['mask'], png(4, 2, bytes([255]) * 8, channels=1))
        layer['mask_sha256'] = self.sha(layer['mask'])
        self.save()
        self.reject('mask support mismatch')

    def test_missing_source_reports_actionable_path(self):
        (self.root / self.item['source']).unlink()
        self.reject('missing regular file:')

    def test_hash_mismatch_is_rejected(self):
        self.put(self.item['source'], b'different source')
        self.reject('SHA-256 mismatch')

    def test_source_path_must_remain_under_repository(self):
        self.item['source'] = '../../../../outside.png'
        self.save()
        self.reject('path escapes repository')

    def test_symlink_source_is_rejected(self):
        source = self.root / self.item['source']
        target = self.root / 'other.png'
        source.rename(target)
        source.symlink_to(target)
        self.reject('symlink path')

    def test_linked_asset_path_cannot_traverse_assets(self):
        document = self.root / self.item['native']
        config = json.loads((document / 'icon.json').read_text())
        config['groups'][0]['layers'][0]['image-name'] = '../0.png'
        self.put(self.item['native'] + '/icon.json', json.dumps(config).encode())
        self.meta['native_document_sha256']['icon.json'] = self.sha(self.item['native'] + '/icon.json')
        self.save()
        self.reject('unsafe linked asset')

    def test_rehashed_linked_asset_still_must_match_semantic_pixels(self):
        name = 'Assets/0.png'
        self.put(self.item['native'] + '/' + name, png(4, 2, bytes([1, 2, 3, 255]) * 8))
        self.meta['native_document_sha256'][name] = self.sha(self.item['native'] + '/' + name)
        self.save()
        self.reject('linked asset differs from semantic parts')

    def test_unlisted_native_file_is_rejected(self):
        self.put(self.item['native'] + '/Assets/extra.png', png(1, 1, bytes(4)))
        self.reject('native document inventory mismatch')

    def test_primary_copy_must_be_byte_identical(self):
        (self.repo / 'App/VeyrandiNorn04.icon/icon.json').write_text('{}')
        self.reject('primary App icon differs')

    def test_stale_individual_archive_is_rejected(self):
        archive_path = self.root / self.item['download']
        with zipfile.ZipFile(archive_path, 'w') as archive:
            archive.writestr('old-file', b'stale')
        self.reject('ZIP inventory mismatch')

    def test_stale_archive_member_with_same_length_is_rejected(self):
        archive_path = self.root / self.item['download']
        with zipfile.ZipFile(archive_path) as archive:
            entries = {name: archive.read(name) for name in archive.namelist()}
        name = 'VeyrandiNorn04.icon/icon.json'
        entries[name] = bytes([entries[name][0] ^ 1]) + entries[name][1:]
        with zipfile.ZipFile(archive_path, 'w') as archive:
            for name, data in entries.items():
                archive.writestr(name, data)
        self.reject('stale ZIP member')

    def test_stale_combined_archive_is_rejected(self):
        with zipfile.ZipFile(self.root / 'all-native-icons.zip', 'w') as archive:
            archive.writestr('manifest.json', b'{}')
        self.reject('ZIP inventory mismatch')

    def test_unsafe_zip_member_is_rejected_without_extracting(self):
        with zipfile.ZipFile(self.root / self.item['download'], 'a') as archive:
            archive.writestr('../escape', b'unsafe')
        self.reject('unsafe ZIP member')
        self.assertFalse((self.repo / 'escape').exists())

    def test_duplicate_zip_member_is_rejected(self):
        with zipfile.ZipFile(self.root / self.item['download'], 'a') as archive:
            with self.assertWarns(UserWarning):
                archive.writestr('materials.json', b'{}')
        self.reject('duplicate ZIP member')

    def test_png_crc_corruption_cannot_hide_behind_refreshed_hash(self):
        data = bytearray((self.root / self.item['source']).read_bytes())
        data[29] ^= 1
        self.put(self.item['source'], data)
        self.item['source_sha256'] = self.sha(self.item['source'])
        self.save()
        self.reject('PNG CRC mismatch')

    def test_unsupported_encoding_is_rejected(self):
        data = bytearray((self.root / self.item['source']).read_bytes())
        data[28] = 1  # Adam7 interlacing, deliberately outside the supported contract.
        data[29:33] = struct.pack('>I', zlib.crc32(data[12:29]))
        self.put(self.item['source'], data)
        self.item['source_sha256'] = self.sha(self.item['source'])
        self.save()
        self.reject('unsupported PNG encoding')

    def test_export_must_really_decode_after_hash_refresh(self):
        name = self.item['exports']['26']['Default']
        self.put(name, b'not a PNG')
        self.meta['native_export_sha256']['26/Default'] = self.sha(name)
        self.save()
        self.reject('invalid PNG signature')

    def test_export_dimensions_are_enforced(self):
        name = self.item['exports']['26']['Default']
        self.put(name, png(2, 2, bytes([10, 20, 30, 255]) * 4))
        self.meta['native_export_sha256']['26/Default'] = self.sha(name)
        self.save()
        self.reject('native export must be 1024x1024')

    def test_missing_appearance_is_rejected(self):
        del self.item['exports']['26']['Default']
        self.save()
        self.reject('export appearance mismatch')

    def test_missing_native_generation_is_rejected(self):
        del self.item['exports']['26']
        self.save()
        self.reject('export generation mismatch')

    def test_raw_capture_crop_must_match_unresampled_pixels(self):
        self.put('simulator-review/crop.png', png(2, 1, bytes([0, 0, 0, 255]) * 2))
        self.capture['cases'][0]['crop_sha256'] = self.sha('simulator-review/crop.png')
        self.save()
        self.reject('raw screenshot crop mismatch')

    def test_capture_sha_is_checked(self):
        self.capture['cases'][0]['screenshot_sha256'] = '0' * 64
        self.save()
        self.reject('SHA-256 mismatch')

    def test_capture_crop_cannot_be_resampled(self):
        self.capture['cases'][0]['crop_resampled'] = True
        self.save()
        self.reject('invalid raw crop')

    def test_capture_crop_cannot_extend_outside_screenshot(self):
        self.capture['cases'][0]['crop_box_pixels'] = [-1, 0, 2, 1]
        self.save()
        self.reject('invalid raw crop')

    def test_manifest_count_cannot_be_stale(self):
        self.manifest['native_exports'] += 1
        self.save()
        self.reject('collection count mismatch')

    def test_material_metadata_cannot_be_stale(self):
        self.meta['source_sha256'] = '0' * 64
        self.save()
        self.reject('stale materials metadata')

    def test_mask_cannot_hide_support_in_transparent_pixels(self):
        layer = self.item['layers'][0]
        support = bytes([255, 255, 0, 0, 0, 0, 0, 0])
        pixels = b''.join(bytes([value, value, value, 0]) for value in support)
        self.put(layer['mask'], png(4, 2, pixels))
        layer['mask_sha256'] = self.sha(layer['mask'])
        self.save()
        self.reject('mask support mismatch')

    def test_png_decompressed_length_is_bounded(self):
        def chunk(kind, body):
            return struct.pack('>I', len(body)) + kind + body + struct.pack('>I', zlib.crc32(kind + body))
        data = (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', 4, 2, 8, 6, 0, 0, 0))
                + chunk(b'IDAT', zlib.compress(bytes(4096))) + chunk(b'IEND', b''))
        self.put(self.item['source'], data)
        self.item['source_sha256'] = self.sha(self.item['source'])
        self.save()
        self.reject('invalid PNG decompressed length/stream')

    def test_png_filter_is_checked_even_for_structural_export_validation(self):
        def chunk(kind, body):
            return struct.pack('>I', len(body)) + kind + body + struct.pack('>I', zlib.crc32(kind + body))
        data = (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', 1024, 1024, 8, 6, 0, 0, 0))
                + chunk(b'IDAT', zlib.compress((b'\x05' + bytes(4096)) * 1024)) + chunk(b'IEND', b''))
        name = self.item['exports']['26']['Default']
        self.put(name, data)
        self.meta['native_export_sha256']['26/Default'] = self.sha(name)
        self.save()
        self.reject('invalid PNG filter')

    def test_capture_path_must_remain_under_repository(self):
        self.capture['cases'][0]['crop'] = '../../../../../outside.png'
        self.save()
        self.reject('path escapes repository')

    def test_native_export_crc_is_checked_after_hash_refresh(self):
        name = self.item['exports']['26']['Default']
        data = bytearray((self.root / name).read_bytes())
        data[-1] ^= 1
        self.put(name, data)
        self.meta['native_export_sha256']['26/Default'] = self.sha(name)
        self.save()
        self.reject('PNG CRC mismatch')

    def test_raw_crop_hash_is_mandatory(self):
        del self.capture['cases'][0]['crop_sha256']
        self.save()
        self.reject('crop_sha256')

    def test_raw_crop_hash_is_checked(self):
        self.capture['cases'][0]['crop_sha256'] = '0' * 64
        self.save()
        self.reject('SHA-256 mismatch')

    def test_raw_crop_uses_filtered_rows_and_offset_pixels(self):
        self.put('simulator-review/home.png', png(4, 2, self.source_pixels, filter_kind=4))
        self.put('simulator-review/crop.png', png(2, 1, self.source_pixels[24:32]))
        case = self.capture['cases'][0]
        case['screenshot_sha256'] = self.sha('simulator-review/home.png')
        case['crop_sha256'] = self.sha('simulator-review/crop.png')
        case['crop_box_pixels'] = [2, 1, 4, 2]
        self.save()
        result = self.run_cli()
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_native_material_can_use_color_part_without_separate_mono_layer(self):
        document = self.root / self.item['native']
        configuration = json.loads((document / 'icon.json').read_text())
        configuration['groups'][0]['layers'] = [layer for layer in configuration['groups'][0]['layers']
                                                  if layer['image-name'] != '0-mono.png']
        (document / 'Assets/0-mono.png').unlink()
        self.put(self.item['native'] + '/icon.json', json.dumps(configuration).encode())
        del self.meta['native_document_sha256']['Assets/0-mono.png']
        self.meta['native_document_sha256']['icon.json'] = self.sha(self.item['native'] + '/icon.json')
        self.item['native_layers'] = self.meta['native_layers'] = 3
        primary = self.repo / 'App/VeyrandiNorn04.icon'
        (primary / 'Assets/0-mono.png').unlink()
        (primary / 'icon.json').write_bytes((document / 'icon.json').read_bytes())
        self.save()
        result = self.run_cli()
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_combined_archive_cannot_be_a_symlink(self):
        archive = self.root / 'all-native-icons.zip'
        other = self.root / 'archive-copy.zip'
        archive.rename(other)
        archive.symlink_to(other)
        self.reject('missing regular ZIP')


    def test_source_canvas_must_match_declared_collection_contract(self):
        self.manifest['checks']['source_size_pixels'] = [1024, 1024]
        self.save()
        self.reject('source canvas mismatch')

    def test_native_document_is_ios_only(self):
        document = self.root / self.item['native']
        configuration = json.loads((document / 'icon.json').read_text())
        configuration['supported-platforms']['squares'] = ['iOS', 'macOS']
        self.put(self.item['native'] + '/icon.json', json.dumps(configuration).encode())
        self.meta['native_document_sha256']['icon.json'] = self.sha(self.item['native'] + '/icon.json')
        (self.repo / 'App/VeyrandiNorn04.icon/icon.json').write_bytes((document / 'icon.json').read_bytes())
        self.save()
        self.reject('native platform must be iOS only')

    def test_rehashed_colored_mono_is_rejected_with_synchronized_delivery_files(self):
        layer = self.item['layers'][0]
        pixels = b''.join(bytes([150, 149, 150, self.source_pixels[i * 4 + 3] if i in (0, 1) else 0])
                          for i in range(8))
        data = png(4, 2, pixels)
        self.put(layer['mono'], data)
        layer['mono_sha256'] = self.sha(layer['mono'])
        member = 'Assets/' + Path(layer['mono']).name
        self.put(self.item['native'] + '/' + member, data)
        self.meta['native_document_sha256'][member] = layer['mono_sha256']
        (self.repo / 'App/VeyrandiNorn04.icon' / member).write_bytes(data)
        self.save()
        self.reject('Mono must be grayscale')


    def fixture_env(self):
        return {**os.environ, 'GIT_INDEX_FILE': str(self.repo / '.git/index')}

    def git(self, *arguments, data=None):
        return subprocess.run(['git', '-C', str(self.repo), *arguments], input=data,
                              env=self.fixture_env(), capture_output=True, check=True).stdout

    def prepare_index(self):
        self.git('init', '-q')
        (self.repo / '.gitignore').write_text('.DS_Store\n')
        self.git('-c', 'core.attributesFile=/dev/null', '-c', 'core.autocrlf=false', 'add', '--all')

    def stage_blob(self, name, payload):
        oid = self.git('hash-object', '-w', '--stdin', data=payload).decode().strip()
        self.git('update-index', '--add', '--cacheinfo', '100644', oid, name)

    def test_fixture_git_and_cli_isolate_inherited_caller_index(self):
        with tempfile.TemporaryDirectory(prefix='veyrandi-caller-index-') as directory:
            caller = Path(directory)
            caller_index = caller / '.git/index'
            caller_env = {**os.environ, 'GIT_INDEX_FILE': str(caller_index)}
            subprocess.run(['git', '-C', str(caller), 'init', '-q'],
                           env=caller_env, capture_output=True, check=True)
            (caller / 'caller-sentinel.txt').write_text('Caller index must remain unchanged.\n')
            subprocess.run(['git', '-C', str(caller), '-c', 'core.attributesFile=/dev/null',
                            'add', 'caller-sentinel.txt'],
                           env=caller_env, capture_output=True, check=True)
            sentinel = caller_index.read_bytes()
            with patch.dict(os.environ, {'GIT_INDEX_FILE': str(caller_index)}):
                self.prepare_index()
                self.assertEqual(caller_index.read_bytes(), sentinel,
                                 'Fixture Git commands changed the inherited caller index')
                result = self.run_cli('--index')
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(caller_index.read_bytes(), sentinel)
                self.assertTrue((self.repo / '.git/index').is_file())

    def test_index_large_staged_inventory_completes_and_detects_changed_metadata(self):
        for number in range(1500):
            self.put(f'proofs/{number:04d}.json', json.dumps({'proof': number}).encode())
        self.prepare_index()
        result = self.run_cli('--index', timeout=30)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('Git index', result.stdout)
        self.put('proofs/1499.json', b'{"proof": "changed after staging"}')
        result = self.run_cli('--index', timeout=30)
        self.assertEqual(result.returncode, 1, result.stderr)
        self.assertIn('proofs/1499.json', result.stderr)

    def test_index_rejects_stale_lfs_export_and_passes_after_correct_pointer_is_staged(self):
        self.prepare_index()
        relative = 'artwork/ios-app-icons/semantic/' + self.item['exports']['26']['Default']
        old = b'older staged native export'
        pointer = ('version https://git-lfs.github.com/spec/v1\noid sha256:'
                   + hashlib.sha256(old).hexdigest() + '\nsize ' + str(len(old)) + '\n').encode()
        self.stage_blob(relative, pointer)
        healthy_worktree = self.run_cli()
        self.assertEqual(healthy_worktree.returncode, 0, healthy_worktree.stderr)
        self.reject(relative, '--index')
        actual = (self.repo / relative).read_bytes()
        pointer = ('version https://git-lfs.github.com/spec/v1\noid sha256:'
                   + hashlib.sha256(actual).hexdigest() + '\nsize ' + str(len(actual)) + '\n').encode()
        self.stage_blob(relative, pointer)
        result = self.run_cli('--index')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('Git index', result.stdout)

    def test_index_rejects_unstaged_new_proof_artifact(self):
        self.prepare_index()
        self.put('new-proof.png', png(1, 1, bytes([1, 2, 3, 255])))
        self.reject('new-proof.png', '--index')

    def test_index_rejects_raw_metadata_bytes_different_from_staged_version(self):
        self.put('proof.json', b'{"reviewed": false}\n')
        self.prepare_index()
        self.put('proof.json', b'{"reviewed": true}\n')
        self.reject('proof.json', '--index')

    def test_index_covers_canonical_source_outside_semantic_directory(self):
        self.prepare_index()
        relative = (self.root / self.item['source']).resolve().relative_to(self.repo.resolve()).as_posix()
        self.stage_blob(relative, b'older canonical source')
        self.reject(relative, '--index')

    def test_index_ignores_gitignored_store_files_and_unrelated_work(self):
        (self.repo / 'unrelated.swift').write_text('old outside icon scope')
        self.prepare_index()
        self.put('.DS_Store', b'ignored Finder state')
        (self.repo / 'unrelated.swift').write_text('new outside icon scope')
        (self.repo / 'unrelated-untracked.txt').write_text('user-owned outside icon scope')
        result = self.run_cli('--index')
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_index_requires_declared_source_even_when_gitignore_hides_untracked_file(self):
        self.prepare_index()
        relative = (self.root / self.item['source']).resolve().relative_to(self.repo.resolve()).as_posix()
        self.git('update-index', '--force-remove', relative)
        (self.repo / '.gitignore').write_text('.DS_Store\noriginal.png\n')
        self.reject(relative, '--index')
