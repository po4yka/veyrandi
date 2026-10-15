"""Owned headless Chrome launches; never attach to a user's browser profile."""
import os
import pathlib
import signal
import subprocess
import time

from chrome_capacity import RenderCapacityTimeout, render_lease


def run_chrome(command, *, profile, timeout):
    """Run once with an isolated profile and reap only this launch's process group."""
    if any(argument.startswith('--user-data-dir') for argument in command):
        raise ValueError('The browser profile must be owned by the render helper.')
    profile = pathlib.Path(profile)
    arguments = [command[0], f'--user-data-dir={profile}', '--no-first-run',
                 '--no-default-browser-check', *command[1:]]
    deadline = time.monotonic() + timeout
    with render_lease(arguments, deadline=deadline, timeout=timeout):
        if time.monotonic() >= deadline:
            raise RenderCapacityTimeout(arguments, timeout)
        return _run_owned(arguments, deadline=deadline)


def _run_owned(arguments, *, deadline):
    process = subprocess.Popen(arguments, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                               text=True, start_new_session=True)
    failure = None
    try:
        stdout, stderr = process.communicate(timeout=max(0, deadline - time.monotonic()))
        result = subprocess.CompletedProcess(arguments, process.returncode, stdout, stderr)
        result.check_returncode()
        return result
    except BaseException as error:
        if isinstance(error, subprocess.CalledProcessError):
            error.add_note(_exit_stderr_note(error.stderr))
        failure = error
        raise
    finally:
        try:
            _reap_owned(process)
        except OSError as cleanup_error:
            if failure is not None:
                raise failure from cleanup_error
            raise


def _exit_stderr_note(stderr):
    limit = 16_384
    if len(stderr) > limit:
        omitted = len(stderr) - limit
        stderr = (stderr[:limit // 2]
                  + f'\n<{omitted} characters omitted; full stderr retained in exception.stderr>\n'
                  + stderr[-limit // 2:])
    return 'Owned browser stderr:\n' + (stderr or '<empty>')


def _reap_owned(process):
    # Group cleanup can be denied even though the directly owned launcher is still
    # signalable. Never let that skip launcher reaping or pipe closure.
    denied = None
    try:
        os.killpg(process.pid, signal.SIGKILL)
    except ProcessLookupError:
        pass
    except OSError as error:
        denied = error
    try:
        if process.poll() is None:
            try:
                process.kill()
            except ProcessLookupError:
                pass
    finally:
        for pipe in (process.stdout, process.stderr):
            if pipe is not None:
                pipe.close()
    process.wait()
    if denied is not None:
        raise denied
