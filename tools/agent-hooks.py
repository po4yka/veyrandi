#!/usr/bin/env python3
"""Veyrandi agent hooks for Claude Code and Codex. Track edits and report context, migration reminders, and stop findings.

Usage: agent-hooks.py session-start|post-edit|stop   (hook JSON on stdin)
The checkout root is CLAUDE_PROJECT_DIR (Claude Code), else the Git top level of the hook directory (Codex).
A Claude Code edit names one file; a Codex apply_patch edit names its files in the patch text.
The script uses only the standard library and runs on Python 3.9, the macOS system version,
because Claude Code can start a hook without the mise environment. Edit hooks do not run validators.
"""
import fcntl
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from contextlib import contextmanager
from pathlib import Path
from typing import Optional

EVENTS = ("session-start", "post-edit", "stop")
LINT_ROOTS = ("App/", "Sources/", "Tests/", "UITests/", "E2ETests/", "SnapshotTests/", "Widgets/", "Share/")
TEST_ROOTS = ("Tests/", "UITests/", "E2ETests/", "SnapshotTests/")
MIGRATION_API = re.compile(
    r"\b(SchemaMigrationPlan|VersionedSchema|MigrationStage|NSMigrationManager|NSMappingModel|"
    r"NSEntityMigrationPolicy|shouldMigrateStoreAutomatically|shouldInferMappingModelAutomatically)\b"
)
# Test patterns apply to Swift test sources; the owner rule applies to linted Swift sources.
TEST_PATTERNS = (
    (re.compile(r"record:\s*\.(all|missing)\b|isRecording\s*=\s*true"), "snapshot recording"),
    (re.compile(r"@(Test|Suite)\b.*\.disabled\(|\bXCTSkip\b"), "skipped test"),
)
OWNER_PATTERN = (re.compile(r"\b(TODO|FIXME)\b(?!\()"), "TODO or FIXME without an owner, such as TODO(name)")
SCREEN_TEXT_ROOT = "docs/design/mockups/"
STATE_DAYS = 7
OUTPUT_LIMIT = 3000
LINE_LIMIT = 200


def session_directory(data):
    return Path(data["cwd"] if isinstance(data.get("cwd"), str) else os.getcwd()).resolve()


def project_root(data):
    directory = session_directory(data)
    declared = os.environ.get("CLAUDE_PROJECT_DIR")
    # A process started from a Claude Code hook can inherit the variable for another checkout; trust it
    # only when the session directory is inside it.
    if declared and (directory == Path(declared).resolve() or Path(declared).resolve() in directory.parents):
        return Path(declared).resolve()
    status, output = run(["git", "rev-parse", "--show-toplevel"], directory)
    return Path(output if status == 0 and output else directory).resolve()


def emit(payload):
    sys.stdout.write(json.dumps(payload))


def context(event, text):
    emit({"hookSpecificOutput": {"hookEventName": event, "additionalContext": text}})


def shorten(text, limit=OUTPUT_LIMIT):
    return text if len(text) <= limit else text[:limit] + " [shortened]"


def run(command, root, timeout=120, limit: Optional[int] = OUTPUT_LIMIT):
    """Run a command in the checkout. Return (exit status, output); the status is None when it cannot start."""
    try:
        result = subprocess.run(command, cwd=root, capture_output=True, text=True, errors="replace",
                                timeout=timeout, check=False)
    except subprocess.TimeoutExpired:
        return 1, f"{command[0]} did not finish in {timeout} seconds."
    except OSError:
        return None, ""
    output = (result.stdout + result.stderr).strip()
    return result.returncode, (shorten(output, limit) if limit else output)


def state_path(root, session):
    name = re.sub(r"[^A-Za-z0-9_-]", "", str(session or "")) or "unknown"
    return root / ".local-output" / "claude-hooks" / f"{name}.json"


@contextmanager
def locked_state(path):
    """Hold the session lock while the caller reads and changes the state; then replace the file atomically."""
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path.with_suffix(".lock"), "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        try:
            saved = json.loads(path.read_text())
        except (OSError, ValueError):
            saved = {}
        if not isinstance(saved, dict):
            saved = {}
        state = {"paths": list(saved.get("paths", [])), "reported": saved.get("reported", "")}
        before = json.dumps(state)
        yield state
        if json.dumps(state) != before:
            handle, temporary = tempfile.mkstemp(dir=str(path.parent), suffix=".tmp")
            with os.fdopen(handle, "w") as file:
                json.dump(state, file)
            os.replace(temporary, path)


def session_start(root, data):
    lines = []
    changes = root / "openspec" / "changes"
    active = sum(1 for folder in changes.iterdir() if folder.is_dir() and folder.name != "archive") \
        if changes.is_dir() else 0
    lines.append(f"Active OpenSpec changes: {active}. Run ./tools/openspec.sh list --json for task progress.")
    if os.environ.get("VEYRANDI_SIMULATOR_ID"):
        lines.append("VEYRANDI_SIMULATOR_ID is set; ./tools/test-ios.sh uses that dedicated Simulator.")
    else:
        lines.append("VEYRANDI_SIMULATOR_ID is not set; set it to a dedicated Simulator before ./tools/test-ios.sh.")
    missing = [tool for tool in ("xcodegen", "swiftlint", "actionlint", "zizmor", "gitleaks")
               if shutil.which(tool) is None]
    if missing:
        lines.append(f"Not on PATH: {', '.join(missing)}. Run `mise install` and activate mise.")
    if (root / "project.yml").is_file() and not (root / "buildServer.json").is_file():
        lines.append("The Swift LSP index is not prepared. Run ./tools/prepare-swift-lsp.sh (docs/swift-lsp.md).")
    lines.append("Other sessions can share this checkout. Stage explicit paths when you commit.")
    cutoff = time.time() - STATE_DAYS * 86400
    for old in (root / ".local-output" / "claude-hooks").glob("*.*"):
        try:
            if old.stat().st_mtime < cutoff:
                old.unlink()
        except OSError:
            pass
    context("SessionStart", "\n".join(lines))


def patch_edits(patch):
    """Return (path, added text, removed text) for each added, updated, or moved file in a Codex patch."""
    edits = []
    for line in patch.splitlines():
        header = re.match(r"\*\*\* (Add|Update|Delete) File: (.+)$", line.strip())
        if header:
            edits.append([header.group(2).strip(), [], [], header.group(1) == "Delete"])
        elif line.strip().startswith("*** Move to: ") and edits:
            edits[-1][0] = line.strip()[len("*** Move to: "):].strip()
        elif edits and line.startswith("+"):
            edits[-1][1].append(line[1:])
        elif edits and line.startswith("-"):
            edits[-1][2].append(line[1:])
    return [(path, "\n".join(added), "\n".join(removed)) for path, added, removed, deleted in edits if not deleted]


def requested_edits(data):
    tool_input = data.get("tool_input")
    tool_input = tool_input if isinstance(tool_input, dict) else {}
    raw = tool_input.get("file_path") or tool_input.get("notebook_path")
    if isinstance(raw, str) and raw:
        added = str(tool_input.get("content") or tool_input.get("new_string") or "")
        return [(raw, added, str(tool_input.get("old_string") or ""))]
    command = tool_input.get("command")
    if isinstance(command, str) and "*** Begin Patch" in command:
        return patch_edits(command)
    return []


def post_edit(root, data):
    # Codex patch paths are relative to the session directory; merge sections that name the same file.
    base = session_directory(data)
    merged = {}
    for raw, added, removed in requested_edits(data):
        path = Path(raw) if os.path.isabs(raw) else base / raw
        try:
            relative = path.resolve().relative_to(root).as_posix()
        except ValueError:
            continue
        if not relative.startswith(".local-output/") and path.is_file():
            previous = merged.get(relative, ("", ""))
            merged[relative] = ("\n".join(filter(None, (previous[0], added))),
                                "\n".join(filter(None, (previous[1], removed))))
    edits = [(relative, added, removed) for relative, (added, removed) in merged.items()]
    if not edits:
        return
    with locked_state(state_path(root, data.get("session_id"))) as state:
        for relative, _, _ in edits:
            if relative not in state["paths"]:
                state["paths"].append(relative)
    notes = []
    for relative, added, removed in edits:
        if not relative.endswith(".swift") or (relative != "Package.swift" and not relative.startswith(LINT_ROOTS)):
            continue
        found = sorted(set(MIGRATION_API.findall(added)) - set(MIGRATION_API.findall(removed)))
        if found:
            notes.append(
                f"{relative} adds {', '.join(found)}. The pre-release data policy in AGENTS.md prohibits migrations "
                "and compatibility paths until the first App Store publication. Change the schema directly unless "
                "the user asked for this."
            )
    notes.extend(screen_text_notes(root, edits))
    if notes:
        context("PostToolUse", "\n\n".join(notes))


def screen_text_notes(root, edits):
    """Report screen text that this edit adds and that breaks a screen text rule (DESIGN.md section 1)."""
    pages = [(relative, added) for relative, added, _ in edits if added and (
        relative.endswith(".xcstrings") or (relative.startswith(SCREEN_TEXT_ROOT) and relative.endswith(".html")))]
    if not pages:
        return []
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import screen_text_lint  # noqa: PLC0415 - load only when an edit touches screen text.
    findings = []
    for relative, added in pages:
        for finding in screen_text_lint.lint_source(relative, (root / relative).read_text(errors="replace")):
            if finding.text in added:
                findings.append(shorten(str(finding), LINE_LIMIT))
    if not findings:
        return []
    return ["Screen text that breaks a screen text rule (DESIGN.md section 1, Simplicity standard; taste review "
            "section C). Each line names the rule and what is wrong. Fix the text, or the layout that the text explains, "
            "or add the text with a reason to tools/screen-text-allow.json:\n" + "\n".join(findings)]


def tracked(root, relative):
    status, _ = run(["git", "ls-files", "--error-unmatch", "--", relative], root)
    return status == 0


def added_lines(root, relative, is_tracked):
    if not is_tracked:
        try:
            return (root / relative).read_text(errors="replace").splitlines()
        except OSError:
            return []
    _, diff = run(["git", "diff", "HEAD", "--unified=0", "--no-color", "--", relative], root, limit=None)
    return [line[1:] for line in diff.splitlines() if line.startswith("+") and not line.startswith("+++")]


def patterns_for(relative):
    if not relative.endswith(".swift"):
        return ()
    patterns = TEST_PATTERNS if relative.startswith(TEST_ROOTS) else ()
    if relative == "Package.swift" or relative.startswith(LINT_ROOTS):
        patterns += (OWNER_PATTERN,)
    return patterns


def changed(root, relative):
    """True when the path differs from HEAD or is new."""
    if not tracked(root, relative):
        return (root / relative).is_file()
    status, _ = run(["git", "diff", "HEAD", "--quiet", "--", relative], root)
    return status == 1


def stale_handoffs(root, paths):
    """Report a changed mockup whose handoff did not change (docs/design/AGENTS.md, change checklist step 3)."""
    findings = []
    for relative in paths:
        if not (relative.startswith(SCREEN_TEXT_ROOT) and relative.endswith(".html")):
            continue
        handoff = relative[:-len(".html")] + ".handoff.md"
        if (root / handoff).is_file() and changed(root, relative) and not changed(root, handoff):
            findings.append(f"{relative}: changed without {handoff}. Add or update its dated section with the "
                            "sources, states, simulated outcomes, and unrun checks.")
    return findings


def stop(root, data):
    if data.get("stop_hook_active"):
        return
    status, _ = run(["git", "rev-parse", "--verify", "-q", "HEAD"], root)
    if status != 0:
        return
    with locked_state(state_path(root, data.get("session_id"))) as state:
        paths = [p for p in state["paths"] if (root / p).is_file()]
        findings = []
        tracked_paths = []
        for relative in paths:
            is_tracked = tracked(root, relative)
            patterns = patterns_for(relative)
            if patterns:
                for line in added_lines(root, relative, is_tracked):
                    for pattern, label in patterns:
                        if pattern.search(line):
                            findings.append(shorten(f"{relative}: {label}: {line.strip()}", LINE_LIMIT))
            if is_tracked:
                tracked_paths.append(relative)
            else:
                # `git diff --check` skips untracked files; compare a new file with an empty one.
                code, output = run(["git", "diff", "--no-index", "--check", "--", os.devnull, relative], root)
                if code and output:
                    findings.append(f"git diff --check {relative}:\n{output}")
        if tracked_paths:
            code, output = run(["git", "diff", "HEAD", "--check", "--", *tracked_paths], root)
            if code and output:
                findings.append(f"git diff --check:\n{output}")
        findings.extend(stale_handoffs(root, paths))
        if not findings:
            return
        digest = hashlib.sha256("\n".join(findings).encode()).hexdigest()
        if digest == state["reported"]:
            return
        state["reported"] = digest
    emit({"decision": "block", "reason": "Review the files that this session edited before you finish. "
          "Fix each item, or state why it is intended:\n" + "\n".join(findings)})


def main():
    if len(sys.argv) != 2 or sys.argv[1] not in EVENTS:
        sys.stderr.write(f"Usage: agent-hooks.py {'|'.join(EVENTS)}\n")
        return 2
    try:
        data = json.loads(sys.stdin.read() or "{}")
    except ValueError:
        data = {}
    if not isinstance(data, dict):
        return 0
    handlers = {"session-start": session_start, "post-edit": post_edit, "stop": stop}
    try:
        handlers[sys.argv[1]](project_root(data), data)
    except Exception as error:  # noqa: BLE001 - a hook failure must not interrupt the session.
        sys.stderr.write(f"veyrandi-automation {sys.argv[1]} hook skipped: {error}\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
