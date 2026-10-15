"""Owned headless Chrome launches; never attach to a user's browser profile."""
import os
import pathlib
import signal
import subprocess


def run_chrome(command, *, profile, timeout):
    """Run once with an isolated profile and reap only this launch's process group."""
    if any(argument.startswith('--user-data-dir') for argument in command):
        raise ValueError('The browser profile must be owned by the render helper.')
    profile = pathlib.Path(profile)
    arguments = [command[0], f'--user-data-dir={profile}', '--no-first-run',
                 '--no-default-browser-check', *command[1:]]
    process = subprocess.Popen(arguments, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                               text=True, start_new_session=True)
    try:
        stdout, stderr = process.communicate(timeout=timeout)
        result = subprocess.CompletedProcess(arguments, process.returncode, stdout, stderr)
        result.check_returncode()
        return result
    finally:
        # Chrome children can retain pipes or outlive their launcher. The new session
        # ensures this cannot signal a personal browser or another render's group.
        try:
            os.killpg(process.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        process.communicate()
