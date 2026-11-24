# Evidence

Revision: `4cdfc9e0` (branch `claude/widget-amounts-a09597`), 2026-11-24. No code is changed. The two
preconditions of task group 1 do not pass, so the build did not start.

## 1.1 Archive of `fix-native-audit`: not done, the archive gate fails

| Command | Result |
| --- | --- |
| `./tools/openspec.sh validate fix-native-audit --strict --no-interactive` | exit 0, "Change 'fix-native-audit' is valid" |
| `./tools/openspec.sh list --json` | `fix-native-audit`: 21 of 21 tasks, status complete |
| `ls -la openspec/changes/fix-native-audit` | `.openspec.yaml`, `design.md`, `proposal.md`, `specs`, `tasks.md`; no `evidence.md` |
| `git log --all --oneline -- openspec/changes/fix-native-audit/evidence.md` | no commit |

The project archive gate (`.agents/skills/openspec-archive-change/SKILL.md`, step 5) requires an `evidence.md`
that records the actual commands and results. `fix-native-audit` has no such file in this branch, in the Git
history, or in the shared checkout. The change is not archived, and the canonical requirement "Lock Screen and
StandBy output permission" keeps its earlier text.

## 1.2 Audit finding: the system mask does not cover all of its risk

The finding, from `openspec/changes/fix-native-audit/design.md`:

> Keep explicit widget selections and apply privacy before publishing. System-cached output needs a safe
> projection because refresh has no delivery acknowledgement.

What the code history shows:

- `0e14a6ce` (2026-11-22 10:58) removed the snapshot from the timeline entry, made the view read the snapshot
  file when WidgetKit renders it, and added `SystemSurfaceSnapshotWriter.invalidate()`, which deletes the file
  and asks for a reload before a more private state appears. `Widgets/SurfaceTimeline.swift` records the
  reason: "WidgetKit can retain this entry after the app withdraws access."
- `eab43174` (2026-11-22 11:07) then made `SystemSurfaceDisplay.disclosure` return generic for each audience,
  because a reload request is not a guarantee that the system replaced its rendered output.

The risk: after the person turns on hidden mode or the app lock, the system can show a widget view that it
rendered before, with amounts and names, until WidgetKit renders the widget again. The app cannot confirm that
render and cannot force it.

| Case | Covered by the system mask |
| --- | --- |
| Locked device, Lock Screen or StandBy: the old render has privacy-sensitive content, and the system covers it when it shows the widget | Yes |
| Unlocked device, Home Screen, Today View, or unlocked Lock Screen: the old render stays visible after hidden mode or the app lock comes on | No |

The scenarios "Hidden mode" and "App lock" of this change require no amount in those states. With detailed
widget content, the app cannot hold them at each moment on an unlocked device. Generic content removed this
risk, because no render held an amount.

Task 1.2 tells the builder to return to the owner in this case. Options for the owner:

1. Accept the interval: hidden mode and the app lock apply to a widget at its next render. Record this in the
   design and in the scenarios.
2. Keep generic widget content, and close this change.
3. Show amounts only on the surfaces where the interval is acceptable to the owner.

## Not started

Task groups 2, 3, and 4. Notes for the build: the snapshot already carries the amounts and names (the intents
read them), and the detailed widget views with their accessible strings are in `Widgets/`. The disclosure rule
in `SystemSurfaceDisplay.disclosure` is the main code change.
