"""Four owned render slots shared by adopting helpers on this POSIX user account."""
import contextlib
import fcntl
import os
import pathlib
import stat
import subprocess
import time

LEASE_DIRECTORY = pathlib.Path('/tmp') / f'veyrandi-browser-render-{os.getuid()}'
RENDER_SLOTS = 4


class RenderCapacityTimeout(subprocess.TimeoutExpired):
    def __str__(self):
        return f'Browser render capacity wait exhausted the original {self.timeout} second deadline.'


def _require_private(descriptor, *, directory):
    value = os.fstat(descriptor)
    valid_type = stat.S_ISDIR(value.st_mode) if directory else stat.S_ISREG(value.st_mode)
    if not valid_type or value.st_uid != os.getuid() or stat.S_IMODE(value.st_mode) & 0o077:
        raise PermissionError('Browser render leases require private paths owned by this user.')
    if not directory and value.st_nlink != 1:
        raise PermissionError('Browser render slots must not have other hard links.')


def _acquire(slots, *, command, deadline, timeout):
    while True:
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            raise RenderCapacityTimeout(command, timeout)
        for descriptor in slots:
            try:
                fcntl.flock(descriptor, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except BlockingIOError:
                continue
            return
        time.sleep(min(0.02, remaining))


@contextlib.contextmanager
def render_lease(command, *, deadline, timeout):
    with contextlib.ExitStack() as resources:
        try:
            os.mkdir(LEASE_DIRECTORY, mode=0o700)
        except FileExistsError:
            pass
        directory = os.open(LEASE_DIRECTORY, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW | os.O_CLOEXEC)
        resources.callback(os.close, directory)
        _require_private(directory, directory=True)
        slots = []
        # Initialize persistent slot inodes once at a time, before competing for
        # render slots. This avoids concurrent creation of the same lock files.
        _acquire([directory], command=command, deadline=deadline, timeout=timeout)
        try:
            for index in range(RENDER_SLOTS):
                descriptor = os.open(f'slot-{index}.lock',
                                     os.O_RDWR | os.O_CREAT | os.O_NOFOLLOW | os.O_CLOEXEC | os.O_NONBLOCK,
                                     0o600, dir_fd=directory)
                resources.callback(os.close, descriptor)
                _require_private(descriptor, directory=False)
                slots.append(descriptor)
        finally:
            fcntl.flock(directory, fcntl.LOCK_UN)
        _acquire(slots, command=command, deadline=deadline, timeout=timeout)
        yield
