#!/usr/bin/env python3
"""Install explicitly; verify offline; never use a personal browser as fallback."""
import argparse
import ctypes
import fcntl
import hashlib
import json
import os
import pathlib
import platform
import stat
import subprocess
import sys
import tempfile
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[1]
PIN = json.loads(pathlib.Path(__file__).with_name('mockup-browser.json').read_text())
SETUP = 'Run python3 tools/mockup_browser.py install from the repository.'


def browser_path(repo_root=ROOT):
    return (pathlib.Path(repo_root) / '.local-output/mockup-browser' / PIN['version']
            / PIN['bundle'] / PIN['executable'])


def verify_bundle(bundle, files, executable):
    """Validate every file before accepting an installed or staged bundle."""
    bundle = pathlib.Path(bundle)
    if bundle.is_symlink() or not bundle.is_dir():
        raise ValueError(f'Missing or unsafe browser bundle. {SETUP}')
    entries = list(bundle.rglob('*'))
    if any(path.is_symlink() or not (path.is_dir() or path.is_file()) for path in entries):
        raise ValueError('Browser bundle contains a link or special file.')
    actual = {path.relative_to(bundle).as_posix() for path in entries if path.is_file()}
    if actual != set(files):
        raise ValueError('Browser file inventory differs from the reviewed pin.')
    for name, expected in files.items():
        path = bundle / name
        with path.open('rb') as source:
            actual_digest = hashlib.file_digest(source, 'sha256').hexdigest()
        if actual_digest != expected:
            raise ValueError(f'Browser integrity mismatch: {name}')
    result = bundle / executable
    if executable not in files or not result.stat().st_mode & 0o111 or not os.access(result, os.X_OK):
        raise ValueError('Pinned browser is not executable.')
    return result


def _cache(repo_root, *, create=False):
    cache = pathlib.Path(repo_root) / '.local-output/mockup-browser'
    if cache.parent.is_symlink():
        raise ValueError('Browser output directory must not be a link.')
    if create:
        cache.parent.mkdir(parents=True, exist_ok=True)
        cache.mkdir(mode=0o700, exist_ok=True)
    if cache.is_symlink() or not cache.is_dir():
        raise ValueError(f'Missing or unsafe browser cache. {SETUP}')
    info = cache.stat()
    if info.st_uid != os.getuid() or stat.S_IMODE(info.st_mode) & 0o077:
        raise ValueError('Browser cache must be owned by this user with private permissions.')
    return cache


def _supported_host():
    if sys.platform != 'darwin' or platform.machine() != 'arm64':
        raise ValueError('The pinned mockup browser supports macOS ARM64 only.')


def verify_runtime(repo_root=ROOT):
    _supported_host()
    cache = _cache(repo_root)
    version = cache / PIN['version']
    if version.is_symlink():
        raise ValueError('Browser version directory must not be a link.')
    return verify_bundle(version / PIN['bundle'], PIN['files'], PIN['executable'])


def verify_archive(archive, expected_size, expected_digest):
    """Reject incomplete or changed bytes before invoking the archive extractor."""
    if archive.is_symlink() or not archive.is_file() or archive.stat().st_size != expected_size:
        raise ValueError('Browser archive size differs from the reviewed pin.')
    with archive.open('rb') as source:
        digest = hashlib.file_digest(source, 'sha256').hexdigest()
    if digest != expected_digest:
        raise ValueError('Browser archive SHA-256 differs from the reviewed pin.')


def _download(destination):
    total = 0
    with urllib.request.urlopen(PIN['url'], timeout=120) as response, destination.open('xb') as output:
        while block := response.read(1024 * 1024):
            total += len(block)
            if total > PIN['archive_bytes']:
                raise ValueError('Browser archive exceeds the pinned size.')
            output.write(block)
    verify_archive(destination, PIN['archive_bytes'], PIN['archive_sha256'])


def publish_runtime(staged, target):
    """Use macOS RENAME_EXCL so even a concurrent empty target is preserved."""
    rename_exclusive = ctypes.CDLL(None, use_errno=True).renamex_np
    rename_exclusive.argtypes = [ctypes.c_char_p, ctypes.c_char_p, ctypes.c_uint]
    rename_exclusive.restype = ctypes.c_int
    # SDK sys/stdio.h: RENAME_EXCL is 0x00000004 (available on supported macOS).
    if rename_exclusive(os.fsencode(staged), os.fsencode(target), 0x00000004) != 0:
        error = ctypes.get_errno()
        raise OSError(error, os.strerror(error), str(target))


def install_runtime(repo_root=ROOT):
    _supported_host()
    cache = _cache(repo_root, create=True)
    descriptor = os.open(cache / 'setup.lock', os.O_RDWR | os.O_CREAT | os.O_NOFOLLOW, 0o600)
    with os.fdopen(descriptor, 'r+') as lock:
        info = os.fstat(lock.fileno())
        if (not stat.S_ISREG(info.st_mode) or info.st_nlink != 1
                or info.st_uid != os.getuid() or stat.S_IMODE(info.st_mode) & 0o077):
            raise ValueError('Unsafe browser setup lock.')
        fcntl.flock(lock, fcntl.LOCK_EX)
        target = cache / PIN['version']
        if target.exists() or target.is_symlink():
            return verify_runtime(repo_root)
        with tempfile.TemporaryDirectory(prefix='.install-', dir=cache) as temporary:
            work = pathlib.Path(temporary)
            archive = work / 'browser.zip'
            _download(archive)
            staged = work / 'runtime'
            staged.mkdir()
            subprocess.run(['/usr/bin/ditto', '-xk', str(archive), str(staged)], check=True)
            verify_bundle(staged / PIN['bundle'], PIN['files'], PIN['executable'])
            publish_runtime(staged, target)
        return verify_runtime(repo_root)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('command', choices=['install', 'verify'])
    arguments = parser.parse_args()
    try:
        runtime = install_runtime() if arguments.command == 'install' else verify_runtime()
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        parser.exit(1, f'{error}\n')
    print(f'Verified mockup browser {PIN["version"]}: {runtime}')


if __name__ == '__main__':
    main()
