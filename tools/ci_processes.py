"""Verify the identity and exit of children that the CI runner owns."""
import contextlib
import errno
import os
import select
import subprocess


def known_process_state(state):
    # macOS ps shows "?E" for a process that is still exiting; it is live until it becomes a zombie.
    return state[0] in "ADILRSTUWXZ" or (state[0] == "?" and "E" in state[1:])


def owned_direct_child_is_zombie(process):
    if process.returncode is not None:
        raise ValueError("Refuse late-exit proof after the owned child was reaped.")
    snapshot = subprocess.run(["ps", "-p", str(process.pid), "-o", "pid=,ppid=,pgid=,uid=,stat="],
                              capture_output=True, text=True, timeout=1, check=True,
                              env=dict(os.environ, COMMAND_MODE="unix2003"))
    fields = snapshot.stdout.split()
    if len(fields) != 5 or not all(value.isdecimal() for value in fields[:4]) or not fields[4]:
        raise ValueError("Owned direct-child exit proof is malformed or not unique.")
    if list(map(int, fields[:4])) != [process.pid, os.getpid(), process.pid, os.geteuid()]:
        raise ValueError("Owned direct-child exit proof has a different identity.")
    if not known_process_state(fields[4]):
        raise ValueError("Owned direct-child exit proof contains an unknown process state.")
    return process.returncode is None and fields[4].startswith("Z")


def observe_owned_exit(process, timeout):
    # Keep the exited leader unreaped, so its PID/group cannot be recycled during cleanup.
    with contextlib.closing(select.kqueue()) as queue:
        event = select.kevent(process.pid, filter=select.KQ_FILTER_PROC,
                              flags=select.KQ_EV_ADD | select.KQ_EV_ONESHOT, fflags=select.KQ_NOTE_EXIT)
        events = queue.control([event], 1, timeout)
        if not events:
            raise subprocess.TimeoutExpired(process.args, timeout)
        result = events[0]
        if result.flags & select.KQ_EV_ERROR:
            error = OSError(result.data, "Owned child exit observation failed.")
            if (result.data == errno.ESRCH and result.ident == process.pid
                    and result.filter == select.KQ_FILTER_PROC and result.fflags & select.KQ_NOTE_EXIT):
                try:
                    if owned_direct_child_is_zombie(process):
                        return  # Only observation is complete; group cleanup still owns reaping.
                except subprocess.TimeoutExpired:
                    raise  # Preserve both metadata and admitted-phase deadlines.
                except (OSError, ValueError, subprocess.SubprocessError) as proof_error:
                    error.add_note("Late-exit proof failed: " + str(proof_error))
            raise error
        if result.ident != process.pid or result.filter != select.KQ_FILTER_PROC or not result.fflags & select.KQ_NOTE_EXIT:
            raise ValueError("Owned child exit observation returned a different event.")


def owned_group_has_live_members(process):
    if process.returncode is not None:
        raise ValueError("Refuse group cleanup after the owned leader was reaped.")
    snapshot = subprocess.run(["ps", "-g", str(process.pid), "-o", "pid=,pgid=,uid=,stat="],
                              capture_output=True, text=True, timeout=1, check=True,
                              env=dict(os.environ, COMMAND_MODE="unix2003"))
    members = []
    for line in snapshot.stdout.splitlines():
        fields = line.split()
        if len(fields) != 4 or not all(value.isdecimal() for value in fields[:3]) or not fields[3]:
            raise ValueError("Owned group metadata is malformed.")
        pid, group, uid = map(int, fields[:3])
        if group != process.pid:
            raise ValueError("Owned group metadata contains a different process group.")
        members.append((pid, uid, fields[3]))
    if sum(pid == process.pid for pid, _uid, _state in members) != 1:
        raise ValueError("Owned group metadata lacks its unreaped leader.")
    if any(uid != os.geteuid() for _pid, uid, _state in members):
        raise PermissionError("Owned group metadata contains a different effective user.")
    unknown = [(pid, state[:16]) for pid, _uid, state in members if not known_process_state(state)]
    if unknown:
        raise ValueError("Owned group metadata contains an unknown process state: " + repr(unknown[:8]))
    return any(not state.startswith("Z") for _pid, _uid, state in members)
