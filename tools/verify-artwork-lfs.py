#!/usr/bin/env python3
"""Verify staged artwork pointers and hydrated working files before checks/builds."""
import argparse
from pathlib import Path
import re
import subprocess
import sys

EXTENSIONS = frozenset('.png .jpg .jpeg .gif .webp .avif .heic .heif .tif .tiff .bmp .ico .icns .svg .pdf .psd .ai .eps .sketch'.split())
POINTER = re.compile(rb'version https://git-lfs.github.com/spec/v1\noid sha256:([0-9a-f]{64})\nsize (0|[1-9][0-9]*)\n')


def git(root, *args, data=None):
    return subprocess.check_output(['git', '-C', str(root), *args], input=data)


def verify(root):
    git(root, 'lfs', 'version')
    entries = git(root, 'ls-files', '--stage', '-z').split(b'\0')
    assets = []
    galleries = []
    errors = []
    for entry in filter(None, entries):
        metadata, raw_name = entry.split(b'\t', 1)
        mode, oid, stage = metadata.decode().split()
        name = raw_name.decode()
        path = Path(name)
        if path.suffix.lower() in EXTENSIONS or (name.startswith('artwork/') and path.suffix.lower() == '.zip'):
            assets.append((name, oid))
            if mode != '100644' or stage != '0':
                errors.append(f'{name}: artwork must be a regular, resolved file')
        if path.suffix == '.html' and name.startswith(('artwork/', 'docs/brand-research/')):
            galleries.append((name, oid))
    if assets:
        names = b''.join(name.encode() + b'\0' for name, _ in assets)
        for label, flags in [('working', []), ('staged', ['--cached'])]:
            values = git(root, 'check-attr', *flags, '-z', '--stdin', 'filter', 'diff', 'merge', 'text', data=names).split(b'\0')
            for index in range(0, len(values) - 1, 3):
                name, attribute, value = (x.decode() for x in values[index:index + 3])
                if value != ('unset' if attribute == 'text' else 'lfs'):
                    errors.append(f'{name}: incorrect {label} {attribute} attribute ({value})')
        oids = b''.join(oid.encode() + b'\n' for _, oid in assets)
        sizes = git(root, 'cat-file', '--batch-check=%(objectsize)', data=oids).splitlines()
        small = [(name, oid) for (name, oid), size in zip(assets, sizes, strict=True) if int(size) <= 1024]
        for (name, _), size in zip(assets, sizes, strict=True):
            if int(size) > 1024:
                errors.append(f'{name}: index contains raw media; stage it through Git LFS')
        contents = git(root, 'cat-file', '--batch', data=b''.join(oid.encode() + b'\n' for _, oid in small))
        # Git checks stat data first and runs the LFS clean filter only on changed files, so no full rehash is needed.
        # Git skips assume-unchanged and skip-worktree entries, so those flags are rejected.
        paths = [name for name, _ in assets]
        for entry in filter(None, git(root, '--literal-pathspecs', 'ls-files', '-v', '-z', '--', *paths).decode().split('\0')):
            if entry[0].islower() or entry[0] == 'S':
                errors.append(f'{entry[2:]}: artwork must not be marked assume-unchanged or skip-worktree')
        # No optional locks: the check never writes the index of a checkout that other sessions share. The stat
        # settings are fixed, so a user setting cannot weaken the comparison.
        stat = ('-c', 'core.fileMode=false', '-c', 'core.checkStat=default', '-c', 'core.trustctime=true',
                '-c', 'core.fsmonitor=false')
        changed = set(git(root, '--no-optional-locks', *stat, '--literal-pathspecs', 'diff', '--no-renames',
                          '--name-only', '-z', '--', *paths).decode().split('\0'))
        offset = 0
        for name, _ in small:
            end = contents.index(b'\n', offset)
            size = int(contents[offset:end].split()[2])
            blob = contents[end + 1:end + 1 + size]
            offset = end + size + 2
            match = POINTER.fullmatch(blob)
            if not match:
                errors.append(f'{name}: index does not contain a canonical LFS pointer')
                continue
            path = root / name
            if path.is_symlink() or not path.is_file():
                errors.append(f'{name}: missing regular artwork file')
                continue
            with path.open('rb') as stream:
                prefix = stream.read(128)
            if prefix.startswith(b'version https://git-lfs.github.com/spec/v1'):
                errors.append(f'{name}: unresolved LFS pointer; run git lfs pull')
            elif path.stat().st_size != int(match[2]) or name in changed:
                errors.append(f'{name}: working bytes differ from the staged LFS object; stage intentional edits')
    for name, oid in galleries:
        path = root / name
        if git(root, 'cat-file', 'blob', oid).startswith(b'version https://git-lfs.github.com/spec/v1\n'):
            errors.append(f'{name}: gallery index contains an LFS pointer; restore and stage HTML text')
        if not path.is_file():
            errors.append(f'{name}: missing gallery')
        elif path.read_bytes().startswith(b'version https://git-lfs.github.com/spec/v1\n'):
            errors.append(f'{name}: unresolved gallery LFS pointer; restore its HTML payload')
        elif 'data:image/' in path.read_text():
            errors.append(f'{name}: embedded image payload; reference a repository file')
    if errors:
        for error in errors:
            print(error, file=sys.stderr)
        print('Install Git LFS, run git lfs install --local and git lfs pull. Stage intentional media edits before checking.', file=sys.stderr)
        return 1
    print(f'Artwork LFS: {len(assets)} staged assets hydrated; {len(galleries)} galleries checked.')
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--repo', type=Path, default=Path(__file__).resolve().parent.parent)
    args = parser.parse_args()
    try:
        return verify(args.repo.resolve())
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        print(f'Artwork LFS verification failed: {error}', file=sys.stderr)
        return 1


if __name__ == '__main__':
    sys.exit(main())
