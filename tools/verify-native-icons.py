#!/usr/bin/env python3
"""Verify exact native icon sources, exports, delivery copies, and capture crops.

PNG support is deliberately bounded to non-interlaced grayscale8, RGB8,
RGBA8, and RGBA16. Unsupported encodings fail; no system decoder or external
Python package is required. This checks artifact integrity, not visual quality.
"""
import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
import stat
import struct
import subprocess
import sys
import tempfile
import zipfile
import zlib

APPEARANCES = ('Default', 'Dark', 'ClearLight', 'ClearDark', 'TintedLight', 'TintedDark')
GENERATIONS = ('26', '27')
MAX_PIXELS = 20_000_000
MAX_FILE_BYTES = 128 * 1024 * 1024
INDEX_BATCH_BYTES = 8 * 1024 * 1024
LFS_POINTER = re.compile(rb'version https://git-lfs.github.com/spec/v1\noid sha256:([0-9a-f]{64})\nsize (0|[1-9][0-9]*)\n')


class InvalidArtifact(ValueError):
    """A collection artifact does not meet its public contract."""


def require(condition, message):
    if not condition:
        raise InvalidArtifact(message)


def confined(repo, base, name):
    require(isinstance(name, str) and name and '\\' not in name and '\0' not in name,
            f'unsafe path: {name!r}')
    relative = PurePosixPath(name)
    require(not relative.is_absolute(), f'unsafe path: {name}')
    candidate = base / name
    # Reject symlinks even when they happen to resolve within the checkout.
    require(not any(p.is_symlink() for p in (candidate, *candidate.parents)), f'symlink path: {name}')
    resolved = candidate.resolve()
    require(resolved.is_relative_to(repo), f'path escapes repository: {name}')
    return resolved


def read_file(path):
    require(path.is_file() and not path.is_symlink(), f'missing regular file: {path}')
    require(path.stat().st_size <= MAX_FILE_BYTES, f'file exceeds size limit: {path}')
    return path.read_bytes()


def load_json(path):
    return json.loads(read_file(path))


def hashed(path, expected):
    data = read_file(path)
    require(isinstance(expected, str) and len(expected) == 64
            and hashlib.sha256(data).hexdigest() == expected, f'SHA-256 mismatch: {path}')
    return data


def paeth(left, up, upper_left):
    prediction = left + up - upper_left
    a, b, c = abs(prediction - left), abs(prediction - up), abs(prediction - upper_left)
    return left if a <= b and a <= c else up if b <= c else upper_left


def decode_png(data, label, *, pixels=True, box=None):
    """Validate every chunk and scanline; reconstruct pixels only when compared."""
    require(data.startswith(b'\x89PNG\r\n\x1a\n'), f'invalid PNG signature: {label}')
    offset, header, image_data, ended = 8, None, bytearray(), False
    idat_started, idat_ended = False, False
    while offset < len(data):
        require(offset + 12 <= len(data), f'truncated PNG chunk: {label}')
        length = struct.unpack_from('>I', data, offset)[0]
        kind = data[offset + 4:offset + 8]
        stop = offset + 12 + length
        require(stop <= len(data), f'truncated PNG payload: {label}')
        body = data[offset + 8:offset + 8 + length]
        crc = struct.unpack_from('>I', data, offset + 8 + length)[0]
        require(zlib.crc32(kind + body) == crc, f'PNG CRC mismatch: {label}')
        require(header is not None or kind == b'IHDR', f'PNG IHDR must be first: {label}')
        if kind == b'IHDR':
            require(header is None and length == 13, f'invalid PNG IHDR: {label}')
            header = struct.unpack('>IIBBBBB', body)
        elif kind == b'IDAT':
            require(not idat_ended, f'non-contiguous PNG IDAT: {label}')
            idat_started = True
            image_data.extend(body)
        elif kind == b'IEND':
            require(length == 0 and idat_started and stop == len(data), f'invalid PNG IEND: {label}')
            ended = True
            break
        else:
            require(kind in (b'PLTE',) or kind[0] & 32, f'unsupported critical PNG chunk: {label}')
            require(kind != b'tRNS', f'unsupported PNG transparency encoding: {label}')
            if idat_started:
                idat_ended = True
        offset = stop
    require(ended and header is not None, f'missing PNG IEND: {label}')
    width, height, depth, color, compression, filtering, interlace = header
    require(0 < width * height <= MAX_PIXELS and width > 0 and height > 0,
            f'PNG dimensions exceed limit: {label}')
    require((depth, color) in ((8, 0), (8, 2), (8, 6), (16, 6))
            and (compression, filtering, interlace) == (0, 0, 0), f'unsupported PNG encoding: {label}')
    channels = {0: 1, 2: 3, 6: 4}[color]
    bpp = channels * (depth // 8)
    stride = width * bpp
    expected = (stride + 1) * height
    inflater = zlib.decompressobj()
    raw = inflater.decompress(image_data, expected + 1)
    require(len(raw) == expected and inflater.eof and not inflater.unused_data and not inflater.unconsumed_tail,
            f'invalid PNG decompressed length/stream: {label}')
    require(all(raw[y * (stride + 1)] <= 4 for y in range(height)), f'invalid PNG filter: {label}')
    if not pixels:
        return width, height, b''
    require(depth == 8, f'pixel comparison requires 8-bit PNG: {label}')
    crop_left, crop_top, crop_right, crop_bottom = (0, 0, width, height) if box is None else box
    require(0 <= crop_left < crop_right <= width and 0 <= crop_top < crop_bottom <= height,
            f'invalid raw crop: {label}')
    output = bytearray()
    previous = bytearray(stride)
    # Every scanline was structurally validated above. Reconstruct only rows
    # needed by the crop, including predecessors required by PNG filters.
    for y in range(crop_bottom):
        start = y * (stride + 1)
        mode = raw[start]
        row = bytearray(raw[start + 1:start + 1 + stride])
        if mode == 1:
            for x in range(bpp, stride):
                row[x] = (row[x] + row[x - bpp]) & 255
        elif mode == 2:
            for x in range(stride):
                row[x] = (row[x] + previous[x]) & 255
        elif mode in (3, 4):
            for x in range(stride):
                left = row[x - bpp] if x >= bpp else 0
                up = previous[x]
                upper_left = previous[x - bpp] if x >= bpp else 0
                prediction = (left + up) // 2 if mode == 3 else paeth(left, up, upper_left)
                row[x] = (row[x] + prediction) & 255
        if y >= crop_top:
            output.extend(row[crop_left * bpp:crop_right * bpp])
        previous = row
    if color == 0:
        rgba = bytearray()
        for value in output:
            rgba.extend((value, value, value, 255))
        output = rgba
    elif color == 2:
        rgba = bytearray()
        for x in range(0, len(output), 3):
            rgba.extend(output[x:x + 3])
            rgba.append(255)
        output = rgba
    return crop_right - crop_left, crop_bottom - crop_top, bytes(output)


def inventory(repo, folder):
    require(folder.is_dir(), f'missing native document: {folder}')
    files = {}
    for path in folder.rglob('*'):
        confined(repo, folder, str(path.relative_to(folder)))
        if path.is_file():
            files[path.relative_to(folder).as_posix()] = read_file(path)
    return files


def verify_zip(path, expected):
    require(path.is_file() and not path.is_symlink(), f'missing regular ZIP: {path}')
    require(path.stat().st_size <= MAX_FILE_BYTES, f'ZIP exceeds size limit: {path}')
    with zipfile.ZipFile(path) as archive:
        names = archive.namelist()
        require(len(names) == len(set(names)), f'duplicate ZIP member: {path}')
        for info in archive.infolist():
            name = PurePosixPath(info.filename)
            mode = info.external_attr >> 16
            require(not name.is_absolute() and '..' not in name.parts and '\\' not in info.filename
                    and not info.is_dir() and not stat.S_ISLNK(mode), f'unsafe ZIP member: {path}: {info.filename}')
        require(set(names) == set(expected), f'ZIP inventory mismatch: {path}')
        for name, data in expected.items():
            info = archive.getinfo(name)
            require(info.file_size == len(data), f'stale ZIP member: {path}: {name}')
            require(archive.read(name) == data, f'stale ZIP member: {path}: {name}')


def git_read(repo, *arguments, data=None):
    # A seekable request removes simultaneous blocking writes to two Git pipes.
    with tempfile.TemporaryFile() as request:
        request.write(data or b'')
        request.seek(0)
        result = subprocess.run(['git', '--literal-pathspecs', '-C', str(repo), *arguments],
                                stdin=request, capture_output=True)
    require(result.returncode == 0,
            'Git index inspection failed: ' + result.stderr.decode('utf-8', errors='replace').strip())
    return result.stdout


def index_blobs(repo, oids):
    """Read unique blobs in bounded batches, avoiding a subprocess per file."""
    request = b''.join(oid.encode('ascii') + b'\n' for oid in oids)
    lines = git_read(repo, 'cat-file', '--batch-check=%(objectname) %(objecttype) %(objectsize)',
                     data=request).splitlines()
    require(len(lines) == len(oids), 'incomplete Git index object inventory')
    batches = []
    batch, batch_bytes = [], 0
    for oid, line in zip(oids, lines, strict=True):
        fields = line.decode('ascii').split()
        require(len(fields) == 3 and fields[:2] == [oid, 'blob'], f'invalid Git index object: {oid}')
        size = int(fields[2])
        require(0 <= size <= MAX_FILE_BYTES, f'Git index blob exceeds artifact limit: {oid}')
        if batch and batch_bytes + size + 128 > INDEX_BATCH_BYTES:
            batches.append(batch)
            batch, batch_bytes = [], 0
        batch.append((oid, size))
        batch_bytes += size + 128
    if batch:
        batches.append(batch)
    for batch in batches:
        payload = git_read(repo, 'cat-file', '--batch',
                           data=b''.join(oid.encode('ascii') + b'\n' for oid, _ in batch))
        offset = 0
        for oid, size in batch:
            end = payload.find(b'\n', offset)
            require(end >= offset, f'incomplete Git index blob header: {oid}')
            require(payload[offset:end].decode('ascii').split() == [oid, 'blob', str(size)],
                    f'inconsistent Git index blob header: {oid}')
            start = end + 1
            require(start + size < len(payload) and payload[start + size:start + size + 1] == b'\n',
                    f'incomplete Git index blob: {oid}')
            yield oid, payload[start:start + size]
            offset = start + size + 1
        require(offset == len(payload), 'unexpected Git index batch data')


def verify_index(repo, source_paths):
    """Check delivery coherence after the working artifacts passed pixel checks."""
    scopes = ['artwork/ios-app-icons/semantic/', 'App/VeyrandiNorn04.icon/', *sorted(source_paths)]
    staged = git_read(repo, 'ls-files', '--cached', '--stage', '-z', '--', *scopes)
    untracked = git_read(repo, 'ls-files', '--others', '--exclude-standard', '-z', '--', *scopes)
    if untracked:
        name = untracked.split(b'\0', 1)[0].decode('utf-8', errors='replace')
        raise InvalidArtifact(f'eligible icon artifact is not staged: {name}')
    entries = {}
    for entry in filter(None, staged.split(b'\0')):
        metadata, raw_name = entry.split(b'\t', 1)
        mode, oid, stage = metadata.decode('ascii').split()
        name = raw_name.decode('utf-8')
        require(mode in ('100644', '100755') and stage == '0' and name not in entries,
                f'icon index entry must be a resolved regular file: {name}')
        entries[name] = (mode, oid)
    require(entries, 'Git index contains no eligible icon artifacts')
    missing_sources = source_paths - entries.keys()
    require(not missing_sources, 'declared canonical source is not staged: ' + ', '.join(sorted(missing_sources)))
    by_oid = {}
    for name, (_, oid) in entries.items():
        by_oid.setdefault(oid, []).append(name)
    for oid, staged_bytes in index_blobs(repo, sorted(by_oid)):
        pointer = LFS_POINTER.fullmatch(staged_bytes)
        for name in by_oid[oid]:
            path = confined(repo, repo, name)
            actual = read_file(path)
            expected_executable = entries[name][0] == '100755'
            require(bool(path.stat().st_mode & 0o111) == expected_executable,
                    f'Git index file mode differs from working artifact: {name}')
            if pointer:
                require(len(actual) == int(pointer[2])
                        and hashlib.sha256(actual).hexdigest() == pointer[1].decode('ascii'),
                        f'Git index LFS descriptor differs from working artifact: {name}')
            else:
                require(not staged_bytes.startswith(b'version https://git-lfs.github.com/spec/v1\n'),
                        f'malformed Git index LFS descriptor: {name}')
                require(actual == staged_bytes, f'Git index bytes differ from working artifact: {name}')
    print(f'Git index: {len(entries)} eligible icon artifacts match the validated working files.')


def compare_layer(key, layer, path, images, rgba, used, size):
    color, mask, mono = (images[field][2] for field in ('png', 'mask', 'mono'))
    alpha = color[3::4]
    require(alpha == mono[3::4], f'Mono alpha mismatch: {path(layer["mono"])}')
    require(mono[::4] == mono[1::4] == mono[2::4], f'Mono must be grayscale: {path(layer["mono"])}')
    support = bytes(255 if value else 0 for value in alpha)
    require(mask[::4] == support and mask[1::4] == support and mask[2::4] == support
            and mask[3::4] == bytes([255]) * size,
            f'mask support mismatch: {path(layer["mask"])}')
    active = 0
    color_path = path(layer['png'])
    for pixel, value in enumerate(alpha):
        if value:
            if used[pixel]:
                raise InvalidArtifact(f'overlapping semantic layers: {key}: {layer["name"]}')
            used[pixel] = 1
            active += 1
            offset = pixel * 4
            if color[offset:offset + 4] != rgba[offset:offset + 4]:
                raise InvalidArtifact(f'assembly pixel mismatch: {color_path}: pixel {pixel}')
    require(active == layer['pixels'], f'layer pixel count mismatch: {path(layer["png"])}')


def verify(repo):
    root = confined(repo, repo, 'artwork/ios-app-icons/semantic')
    manifest_path = root / 'manifest.json'
    manifest_bytes = read_file(manifest_path)
    manifest = json.loads(manifest_bytes)
    review = root / 'simulator-review'
    captures_bytes = read_file(review / 'manifest.json')
    # Every compared image is pinned by SHA-256 in these two manifests, so equal bytes give the same pixel result.
    pixel_key = hashlib.sha256(b''.join(hashlib.sha256(part).digest() for part in
                                        (Path(__file__).read_bytes(), manifest_bytes, captures_bytes))).hexdigest()
    stamp = repo / '.local-output' / 'native-icon-pixels.sha256'
    compare = not (stamp.is_file() and stamp.read_text() == pixel_key)
    items = manifest['items']
    require(items and len({item['key'] for item in items}) == len(items), 'empty or duplicate icon items')
    require(tuple(manifest['appearances']) == APPEARANCES, 'appearance contract mismatch')
    require(tuple(map(str, manifest['checks']['native_generations'])) == GENERATIONS, 'generation contract mismatch')
    canvas = manifest['checks']['source_size_pixels']
    require(isinstance(canvas, list) and len(canvas) == 2
            and all(type(value) is int and value > 0 for value in canvas)
            and canvas[0] * canvas[1] <= MAX_PIXELS, 'invalid source_size_pixels collection contract')
    combined = {'manifest.json': manifest_bytes}
    parts = exports = 0
    primary = None
    source_paths = set()
    for item in items:
        key = item['key']
        path = lambda name: confined(repo, root, name)
        source_path = path(item['source'])
        source_paths.add(source_path.relative_to(repo).as_posix())
        source = decode_png(hashed(source_path, item['source_sha256']), source_path, pixels=compare)
        width, height, rgba = source
        require((width, height) == tuple(canvas), f'source canvas mismatch: {source_path}: expected {canvas}')
        used = bytearray(width * height)
        known_assets = set()
        required_color_assets = set()
        require(item['layers'], f'empty semantic layers: {key}')
        for layer in item['layers']:
            images = {}
            for field in ('png', 'mask', 'mono'):
                p = path(layer[field])
                images[field] = decode_png(hashed(p, layer[field + '_sha256']), p, pixels=compare)
                require(images[field][:2] == (width, height), f'layer dimensions mismatch: {p}')
            if compare:
                compare_layer(key, layer, path, images, rgba, used, width * height)
            known_assets.update((layer['png_sha256'], layer['mono_sha256']))
            required_color_assets.add(layer['png_sha256'])
            parts += 1
        require(not compare or used == bytearray(bool(a) for a in rgba[3::4]), f'assembly gap or extra pixels: {key}')
        metadata = load_json(path(item['metadata']))
        require(all(metadata.get(field) == value for field, value in item.items()), f'stale materials metadata: {key}')
        document = path(item['native'])
        files = inventory(repo, document)
        require(set(files) == set(metadata['native_document_sha256']), f'native document inventory mismatch: {document}')
        for name, data in files.items():
            require(hashlib.sha256(data).hexdigest() == metadata['native_document_sha256'][name],
                    f'native document SHA-256 mismatch: {document / name}')
        configuration = json.loads(files['icon.json'])
        require(configuration.get('supported-platforms') == {'squares': ['iOS']},
                f'native platform must be iOS only: {document}')
        groups = configuration['groups']
        require(1 <= len(groups) <= 4, f'native document must have one to four groups: {document}')
        layers = [layer for group in groups for layer in group['layers']]
        require(len(groups) == item['native_groups'] and len(layers) == item['native_layers'],
                f'native layer/group count mismatch: {document}')
        linked = {'icon.json'}
        linked_hashes = set()
        for layer in layers:
            name = layer['image-name']
            require(isinstance(name, str) and PurePosixPath(name).name == name and '\\' not in name,
                    f'unsafe linked asset: {document}: {name}')
            member = 'Assets/' + name
            require(member in files, f'missing linked asset: {document / member}')
            digest = hashlib.sha256(files[member]).hexdigest()
            require(digest in known_assets, f'linked asset differs from semantic parts: {document / member}')
            linked_hashes.add(digest)
            linked.add(member)
        require(linked == set(files) and required_color_assets <= linked_hashes, f'unlinked semantic/native assets: {document}')
        require(set(item['exports']) == set(GENERATIONS), f'export generation mismatch: {key}')
        export_keys = set()
        for generation, styles in item['exports'].items():
            require(set(styles) == set(APPEARANCES), f'export appearance mismatch: {key}: {generation}')
            for appearance, name in styles.items():
                export_key = generation + '/' + appearance
                export_keys.add(export_key)
                export_path = path(name)
                dimensions = decode_png(hashed(export_path, metadata['native_export_sha256'][export_key]),
                                        export_path, pixels=False)[:2]
                require(dimensions == (1024, 1024), f'native export must be 1024x1024: {export_path}')
                exports += 1
        require(set(metadata['native_export_sha256']) == export_keys, f'stale export hash inventory: {key}')
        archive_files = {document.name + '/' + name: data for name, data in files.items()}
        archive_files['materials.json'] = read_file(path(item['metadata']))
        verify_zip(path(item['download']), archive_files)
        combined.update({item['native'] + '/' + name: data for name, data in files.items()})
        if key == 'norn-04':
            primary = files
    require((len(items), parts, exports) == (manifest['designs'], manifest['semantic_layers'], manifest['native_exports']),
            'collection count mismatch')
    verify_zip(root / 'all-native-icons.zip', combined)
    require(primary is not None, 'missing canonical norn-04 icon')
    app = confined(repo, repo, 'App/VeyrandiNorn04.icon')
    require(inventory(repo, app) == primary, f'primary App icon differs from canonical norn-04: {app}')
    captures = json.loads(captures_bytes)
    require(confined(repo, review, captures['primary_document']) == app, 'capture primary document mismatch')
    require(captures['cases'] and len(captures['cases']) == captures['verified_appearance_captures'],
            'capture count mismatch')
    for case in captures['cases']:
        screenshot_path = confined(repo, review, case['screenshot'])
        crop_path = confined(repo, review, case['crop'])
        crop = decode_png(hashed(crop_path, case['crop_sha256']), crop_path, pixels=compare)
        box = case['crop_box_pixels']
        require(len(box) == 4 and all(type(value) is int for value in box), f'invalid crop box: {crop_path}')
        require(case['crop_resampled'] is False, f'invalid raw crop: {crop_path}')
        expected = decode_png(hashed(screenshot_path, case['screenshot_sha256']), screenshot_path,
                              pixels=compare, box=box)
        require(not compare or crop == expected, f'raw screenshot crop mismatch: {crop_path}')
    if compare:
        stamp.parent.mkdir(exist_ok=True)
        stamp.write_text(pixel_key)
    print(f'Native icons: {len(items)} exact source assemblies, {parts} semantic parts, {exports} native exports, '
          f'{len(items) + 1} archives, primary 04 copy, {len(captures["cases"])} raw captures verified'
          + ('.' if compare else '; pixels match the last pass with the same manifests.'))
    return source_paths


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--repo', type=Path, default=Path(__file__).resolve().parent.parent)
    parser.add_argument('--index', action='store_true', help='Also compare eligible icon working files with the Git index.')
    args = parser.parse_args()
    try:
        repo = args.repo.resolve()
        source_paths = verify(repo)
        if args.index:
            verify_index(repo, source_paths)
        return 0
    except (OSError, ValueError, KeyError, TypeError, IndexError, struct.error, zlib.error, zipfile.BadZipFile,
            zipfile.LargeZipFile, RuntimeError) as error:
        print(f'Native icon verification failed: {error}', file=sys.stderr)
        return 1


if __name__ == '__main__':
    sys.exit(main())
