# Design

## Decision

Apple CI runs on macOS. Use standard Python kqueue with NOTE_EXIT to observe a command exit without calling wait or poll. The unreaped leader retains the owned PID and process group through cleanup. Do not add a supervisor, ctypes ABI binding, platform compatibility path or success retry.

Before every group signal, read only PID, PGID, UID and STAT from bounded ps output. Require the original unreaped leader and only the current effective UID in the group. Reject malformed metadata, a missing/reaped leader or foreign ownership. A group with no live members needs final leader reaping, not a signal. Live descendants still receive bounded INT, TERM and KILL escalation. If the last live member exits between observation and signal, Darwin can return EPERM. Only a fresh successful same-anchor observation proving no live members can finish that cleanup; live members or an unknown recheck preserve the original denial. Do not poll/reap the leader during escalation. Reap it after no live members remain; remaining live members or denial are failures.

Keep creation-receipt cancellation protection, phase-deadline deferral, delayed INT/TERM delivery, direct-child fallback reaping and original error notes. Snapshot failure must not mean an empty group. Preserve nonzero child exits. Cleanup errors never become native acceptance.

## Evidence and limits

Closed Goal5 failed before build/native: outcome da2ee07245d3c961e3016661221b38bb87c247f9b0c3b09c62c96ad63f52f54a retained EPERM for group44896. Its historical membership was not recorded, so zombie origin is not established for that event.

A real synthetic exited/unreaped child was Z and killpg0 returned EPERM; after wait it returned ESRCH. Twelve reaped short children returned ESRCH. A live descendant remained reachable after leader.wait0. A real kqueue NOTE_EXIT probe preserved the zombie leader until explicit wait. These prove the lifetime distinction, not a codesign or SDK cause.

The new public owned_command regression was observed red on unchanged helper for exits0 and7 when it unnecessarily tried group signaling; the recycled/reaped-leader regression also failed. Existing timeout/cancellation/descendant and live-denial tests remain required. Normal Gate/Goal qualification and full repository check remain pending after parent approval.
