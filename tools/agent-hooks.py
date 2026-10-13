#!/usr/bin/env python3
"""Veyrandi agent hooks for Claude Code and Codex. They report context and check results; they never deny a tool call.

Usage: agent-hooks.py session-start|post-edit|stop   (hook JSON on stdin)
The checkout root is CLAUDE_PROJECT_DIR (Claude Code), else the Git top level of the hook directory (Codex).
A Claude Code edit names one file; a Codex apply_patch edit names its files in the patch text.
The script uses only the standard library and runs on Python 3.9, the macOS system version,
because Claude Code can start a hook without the mise environment. A missing tool skips its check.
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
LINT_ROOTS = ("App/", "Sources/", "Tests/", "UITests/", "E2ETests/", "SnapshotTests/")
TEST_ROOTS = ("Tests/", "UITests/", "E2ETests/", "SnapshotTests/")
PROPERTY_LISTS = (".plist", ".xcprivacy", ".entitlements")
SKILL_PATHS = (".agents/skills/", ".claude/skills/", ".claude/commands/opsx/")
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
STATE_DAYS = 7
OUTPUT_LIMIT = 3000
LINE_LIMIT = 200
CHECK_BUDGET = 240  # Seconds for the per-file checks; the registered hook timeout is 360.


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
    active = []
    if changes.is_dir():
        for folder in sorted(p for p in changes.iterdir() if p.is_dir() and p.name != "archive"):
            tasks = folder / "tasks.md"
            text = tasks.read_text(errors="replace") if tasks.is_file() else ""
            done = len(re.findall(r"^\s*- \[[xX]\]", text, re.MULTILINE))
            total = done + len(re.findall(r"^\s*- \[ \]", text, re.MULTILINE))
            active.append(f"{folder.name} ({done}/{total} tasks)")
    lines.append("Active OpenSpec changes: " + (", ".join(active) if active else "none") + ".")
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


def swift_checks(root, relative, added, removed, problems, notes):
    if relative != "Package.swift" and not relative.startswith(LINT_ROOTS):
        return
    if shutil.which("xcrun"):
        before = (root / relative).read_bytes()
        run(["xcrun", "swift-format", "format", "-i", relative], root)
        if (root / relative).read_bytes() != before:
            notes.append(f"swift-format reformatted {relative}. Read it again before the next exact edit or patch.")
        status, output = run(["xcrun", "swift-format", "lint", "--strict", relative], root)
        if status or output:
            problems.append(f"swift-format lint --strict {relative}:\n{output}")
    if shutil.which("swiftlint"):
        status, output = run(["swiftlint", "lint", "--strict", "--quiet", "--no-cache", "--force-exclude", relative], root)
        if status or output:
            problems.append(f"swiftlint lint --strict {relative}:\n{output}")
    found = sorted(set(MIGRATION_API.findall(added)) - set(MIGRATION_API.findall(removed)))
    if found:
        notes.append(
            f"{relative} adds {', '.join(found)}. The pre-release data policy in AGENTS.md prohibits migrations "
            "and compatibility paths until the first App Store publication. Change the schema directly unless "
            "the user asked for this."
        )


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
    problems, notes = [], []
    deadline = time.time() + CHECK_BUDGET
    skipped = []
    for relative, added, removed in edits:
        if time.time() > deadline:
            skipped.append(relative)
            continue
        check_file(root, relative, added, removed, problems, notes)
    if skipped:
        notes.append(f"The edit check stopped after {CHECK_BUDGET} seconds. Not checked: {', '.join(skipped)}.")
    # A patch can touch many files of one change or one skill; validate each once.
    paths = [relative for relative, _, _ in edits]
    changes = sorted({m.group(1) for m in (re.match(r"openspec/changes/([^/]+)/", p) for p in paths)
                      if m and m.group(1) != "archive"})
    for name in changes if (root / "tools/openspec.sh").is_file() else ():
        status, output = run(["./tools/openspec.sh", "validate", name, "--strict", "--no-interactive"], root)
        if status:
            notes.append(f"./tools/openspec.sh validate {name} --strict --no-interactive failed. "
                         f"Fix it before you implement behavior:\n{output}")
    if any(p.startswith(SKILL_PATHS) or p == "skills-lock.json" for p in paths) and \
            (root / "tools/verify-skills.py").is_file():
        status, output = run(["python3", "tools/verify-skills.py"], root)
        if status:
            notes.append("tools/verify-skills.py failed. Update skills-lock.json hashes and provenance "
                         f"(docs/agent-workflow.md, Skill maintenance):\n{output}")
    if problems:
        emit({"decision": "block", "reason": "\n\n".join(problems + notes)})
    elif notes:
        context("PostToolUse", "\n\n".join(notes))


def check_file(root, relative, added, removed, problems, notes):
    if relative.endswith(".swift"):
        swift_checks(root, relative, added, removed, problems, notes)
    elif relative == "project.yml" and shutil.which("xcodegen"):
        status, output = run(["python3", "tools/verify-project.py", "--write"], root, timeout=300)
        if status:
            problems.append(f"python3 tools/verify-project.py --write failed:\n{output}")
        elif status == 0:
            notes.append("Regenerated Veyrandi.xcodeproj from project.yml with tools/verify-project.py --write.")
    elif relative.startswith(".github/workflows/") and relative.endswith((".yml", ".yaml")):
        for command in (["actionlint", relative], ["zizmor", "--offline", "--no-progress", relative]):
            status, output = run(command, root)
            if status:
                problems.append(f"{' '.join(command)}:\n{output}")
    elif relative.endswith(PROPERTY_LISTS):
        status, output = run(["plutil", "-lint", relative], root)
        if status:
            problems.append(f"plutil -lint {relative}:\n{output}")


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


def stop(root, data):
    if data.get("stop_hook_active"):
        return
    status, _ = run(["git", "rev-parse", "--verify", "-q", "HEAD"], root)
    if status != 0:
        return
    with locked_state(state_path(root, data.get("session_id"))) as state:
        paths = [p for p in state["paths"] if (root / p).is_file()]
        findings = []
        for relative in paths:
            is_tracked = tracked(root, relative)
            for line in added_lines(root, relative, is_tracked):
                for pattern, label in patterns_for(relative):
                    if pattern.search(line):
                        findings.append(shorten(f"{relative}: {label}: {line.strip()}", LINE_LIMIT))
            if not is_tracked:
                # `git diff --check` skips untracked files; compare a new file with an empty one.
                code, output = run(["git", "diff", "--no-index", "--check", "--", os.devnull, relative], root)
                if code and output:
                    findings.append(f"git diff --check {relative}:\n{output}")
        tracked_paths = [p for p in paths if tracked(root, p)]
        if tracked_paths:
            code, output = run(["git", "diff", "HEAD", "--check", "--", *tracked_paths], root)
            if code and output:
                findings.append(f"git diff --check:\n{output}")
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
