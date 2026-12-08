#!/usr/bin/env python3
"""Veyrandi agent hooks for Claude Code and Codex. Track edits and report context, migration reminders, and stop findings.

Usage: agent-hooks.py session-start|post-edit|stop   (hook JSON on stdin)
The checkout root is the Git top level of the session directory, else CLAUDE_PROJECT_DIR when it contains that directory.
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
LINT_ROOTS = ("App/", "Mac/", "Sources/", "Tests/", "UITests/", "MacUITests/", "E2ETests/", "SnapshotTests/",
              "Widgets/", "Share/")
TEST_ROOTS = ("Tests/", "UITests/", "MacUITests/", "E2ETests/", "SnapshotTests/")
SCREEN_ROOTS = ("Sources/VeyrandiUI/", "App/", "Widgets/", "Share/", "Mac/")
SCREEN_NOTE = (
    "{path} is the first screen file that this session edits. Read the DESIGN.md sections that its section map "
    "names for this screen. Before you report that the work is done, run the design-review skill "
    "(.agents/skills/design-review/SKILL.md). Use the ios-accessibility skill "
    "(.agents/skills/ios-accessibility/SKILL.md) when labels, colors, input, privacy, or motion change."
)
COMMENT_LIMIT = 3
MIGRATION_API = re.compile(
    r"\b(SchemaMigrationPlan|VersionedSchema|MigrationStage|NSMigrationManager|NSMappingModel|"
    r"NSEntityMigrationPolicy|shouldMigrateStoreAutomatically|shouldInferMappingModelAutomatically)\b"
)
# Test patterns apply to Swift test sources; the owner rule applies to linted Swift sources.
TEST_PATTERNS = (
    (re.compile(r"record:\s*\.(all|missing)\b|isRecording\s*=\s*true"), "snapshot recording"),
    (re.compile(r"@(Test|Suite)\b.*\.disabled\(|\bXCTSkip\b"), "skipped test"),
)
OWNER_PATTERN = (re.compile(r"\b(TODO|FIXME)\b(?!\()"), "TODO or FIXME; track the work in an issue, not in Swift code")
STATE_DAYS = 7
MIN_FREE_GB = 40
OUTPUT_LIMIT = 3000
LINE_LIMIT = 200


def session_directory(data):
    return Path(data["cwd"] if isinstance(data.get("cwd"), str) else os.getcwd()).resolve()


def project_root(data):
    directory = session_directory(data)
    # A session worktree under .claude/worktrees/ is inside the main checkout, so the Git top level of the
    # session directory comes first. A process started from a Claude Code hook can inherit the variable
    # for another checkout; trust it only when the session directory is inside it.
    status, output = run(["git", "rev-parse", "--show-toplevel"], directory)
    if status == 0 and output:
        return Path(output).resolve()
    declared = os.environ.get("CLAUDE_PROJECT_DIR")
    if declared and (directory == Path(declared).resolve() or Path(declared).resolve() in directory.parents):
        return Path(declared).resolve()
    return directory


def emit(payload):
    sys.stdout.write(json.dumps(payload))


def context(event, text):
    emit({"hookSpecificOutput": {"hookEventName": event, "additionalContext": text}})


def shorten(text, limit=OUTPUT_LIMIT):
    return text if len(text) <= limit else text[:limit] + " [shortened]"


def run(command, root, timeout=30, limit: Optional[int] = OUTPUT_LIMIT):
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
        reported = saved.get("reported")
        comments = saved.get("comments")
        state = {"paths": list(saved.get("paths", [])), "reported": list(reported) if isinstance(reported, list) else [],
                 "screen_noted": saved.get("screen_noted") is True,
                 "comments": dict(comments) if isinstance(comments, dict) else {}}
        before = json.dumps(state)
        yield state
        if json.dumps(state) != before:
            handle, temporary = tempfile.mkstemp(dir=str(path.parent), suffix=".tmp")
            with os.fdopen(handle, "w") as file:
                json.dump(state, file)
            os.replace(temporary, path)


def tasks_done(path):
    try:
        text = path.read_text(errors="replace")
    except OSError:
        return False
    return bool(re.search(r"^\s*- \[x\]", text, re.MULTILINE)) and not re.search(r"^\s*- \[ \]", text, re.MULTILINE)


def merged_worktrees(root):
    """Return the session worktrees under .claude/worktrees/ whose branch or detached commit is merged into HEAD.

    A worktree whose commit is on the first-parent line of HEAD has no commits of its own: it can be a new session
    that still runs, so it is not named, as tools/clean-worktrees.py keeps it too.
    """
    sessions = root / ".claude" / "worktrees"
    listed, listing = run(["git", "worktree", "list", "--porcelain"], root, timeout=10, limit=None)
    found, merged = run(["git", "branch", "--merged", "HEAD", "--format=%(refname:short)"], root, timeout=10,
                        limit=None)
    walked, line_of_head = run(["git", "rev-list", "--first-parent", "HEAD"], root, timeout=10, limit=None)
    if listed != 0 or found != 0 or walked != 0:
        return []
    merged_branches = set(merged.split())
    first_parent = set(line_of_head.split())
    names, path, commit = [], None, None
    for line in listing.splitlines():
        if line.startswith("worktree "):
            path = Path(line[len("worktree "):]).resolve()
        elif line.startswith("HEAD "):
            commit = line[len("HEAD "):]
        elif path is None or path.parent != sessions or commit in first_parent:
            continue
        elif line.startswith("branch refs/heads/") and line[len("branch refs/heads/"):] in merged_branches:
            names.append(path.name)
        elif line == "detached" and run(["git", "merge-base", "--is-ancestor", commit, "HEAD"], root, timeout=10)[0] == 0:
            names.append(path.name)
    return names


def mise_simulator(root):
    """Return the Simulator UDID that the [env] of .mise.local.toml gives, as tools/test-ios.sh reads it."""
    if shutil.which("mise") is None:
        return ""
    try:
        result = subprocess.run(["mise", "env", "--json"], cwd=root, capture_output=True, text=True, timeout=10,
                                check=False)
        value = json.loads(result.stdout).get("VEYRANDI_SIMULATOR_ID", "") if result.returncode == 0 else ""
    except (OSError, subprocess.TimeoutExpired, ValueError, AttributeError):
        return ""
    return value if isinstance(value, str) else ""


def session_start(root, data):
    lines = []
    changes = root / "openspec" / "changes"
    folders = sorted(folder for folder in changes.iterdir() if folder.is_dir() and folder.name != "archive") \
        if changes.is_dir() else []
    lines.append(f"Active OpenSpec changes: {len(folders)}. Run ./tools/openspec.sh list --json for task progress.")
    ready = [folder.name for folder in folders if tasks_done(folder / "tasks.md")]
    if ready:
        lines.append(shorten(f"Every task is done in {', '.join(ready)}. Verify the evidence and archive "
                             "(docs/development-workflow.md#3-verify-and-archive).", LINE_LIMIT * 2))
    if os.environ.get("VEYRANDI_SIMULATOR_ID"):
        lines.append("VEYRANDI_SIMULATOR_ID is set; ./tools/test-ios.sh uses that dedicated Simulator.")
    elif mise_simulator(root):
        lines.append("VEYRANDI_SIMULATOR_ID comes from .mise.local.toml; ./tools/test-ios.sh uses that dedicated Simulator.")
    else:
        lines.append("VEYRANDI_SIMULATOR_ID is not set. Write it one time in the ignored .mise.local.toml of the "
                     "main checkout (docs/testing.md#run-tests).")
    missing = [tool for tool in ("xcodegen", "swiftlint", "actionlint", "zizmor", "gitleaks")
               if shutil.which(tool) is None]
    if missing:
        lines.append(f"Not on PATH: {', '.join(missing)}. Run `mise install` and activate mise.")
    if (root / "project.yml").is_file() and not (root / "buildServer.json").is_file():
        lines.append("The Swift LSP index is not prepared. Run ./tools/prepare-swift-lsp.sh (docs/swift-lsp.md).")
    lines.append("Other sessions can share this checkout. Stage explicit paths when you commit.")
    merged = merged_worktrees(root)
    if merged:
        lines.append(shorten(f"Worktrees whose branch is merged: {', '.join(merged)}. Remove each one with "
                             "`git worktree remove` after its session ends (docs/agent-workflow.md).", LINE_LIMIT * 2))
    free = shutil.disk_usage(root).free // 10**9
    if free < MIN_FREE_GB:
        lines.append(f"Free disk space is {free} GB. Remove merged worktrees and unused DerivedData before a build.")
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
    raw = tool_input.get("file_path") or tool_input.get("notebook_path") or tool_input.get("filePath")
    if isinstance(raw, str) and raw:
        added = str(tool_input.get("content") or tool_input.get("new_string") or tool_input.get("newString") or "")
        return [(raw, added, str(tool_input.get("old_string") or tool_input.get("oldString") or ""))]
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
        # An Xcode MCP path starts with the project group, such as Veyrandi/Sources/File.swift.
        if not path.is_file() and not os.path.isabs(raw) and "/" in raw:
            path = base / raw.split("/", 1)[1]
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
    screens = [relative for relative, _, _ in edits
               if relative.startswith(SCREEN_ROOTS) and relative.endswith((".swift", ".xcstrings"))]
    with locked_state(state_path(root, data.get("session_id"))) as state:
        for relative, _, _ in edits:
            if relative not in state["paths"]:
                state["paths"].append(relative)
    notes = []
    sources = [edit for edit in edits if linted_swift(edit[0])]
    for relative, added, removed in sources:
        found = sorted(set(MIGRATION_API.findall(added)) - set(MIGRATION_API.findall(removed)))
        if found:
            notes.append(
                f"{relative} adds {', '.join(found)}. The pre-release data policy in AGENTS.md prohibits migrations "
                "and compatibility paths until the first App Store publication. Change the schema directly unless "
                "the user asked for this."
            )
    comments = added_comments(root, sources)
    if comments:
        with locked_state(state_path(root, data.get("session_id"))) as state:
            for relative, lines in comments.items():
                known = state["comments"].setdefault(relative, [])
                known.extend(line for line in lines if line not in known)
    notes.extend(comment_notes(comments))
    notes.extend(screen_text_notes(root, edits))
    if screens:
        with locked_state(state_path(root, data.get("session_id"))) as state:
            if not state["screen_noted"]:
                state["screen_noted"] = True
                notes.append(SCREEN_NOTE.format(path=screens[0]))
    if notes:
        context("PostToolUse", "\n\n".join(notes))


def linted_swift(relative):
    return relative.endswith(".swift") and (relative == "Package.swift" or relative.startswith(LINT_ROOTS))


def added_comments(root, sources):
    """Return the Swift comment lines that this edit adds, by path; ADR 0001 bans comments in Swift code."""
    sources = [(relative, added, removed) for relative, added, removed in sources if "//" in added or "/*" in added]
    if not sources:
        return {}
    swift_comments = load_swift_comments()
    found = {}
    for relative, added, removed in sources:
        replaced = comment_lines(swift_comments, removed)
        lines = [line for line in comment_lines(swift_comments, (root / relative).read_text(errors="replace"))
                 if line in added and line not in replaced]
        if lines:
            status, committed = run(["git", "show", f"HEAD:{relative}"], root, limit=None)
            kept = comment_lines(swift_comments, committed) if status == 0 else []
            lines = [line for line in lines if line not in kept]
        if lines:
            found[relative] = lines
    return found


def comment_notes(found):
    notes = []
    for relative, lines in found.items():
        if lines:
            shown = "\n".join(shorten(line, LINE_LIMIT) for line in lines[:COMMENT_LIMIT])
            more = f"\n(and {len(lines) - COMMENT_LIMIT} more)" if len(lines) > COMMENT_LIMIT else ""
            notes.append(
                f"{relative} adds Swift comments:\n{shown}{more}\nSwift code has no comments, also no `///` doc "
                "comments and no MARK lines (docs/adr/0001-no-code-comments.md). Remove them. Put the meaning in "
                "names, types, or tests, a decision in an ADR, and a known defect in an issue."
            )
    return notes


def comment_lines(swift_comments, source):
    """Return the distinct stripped lines of the comments in a Swift source, tool directives excluded."""
    lines = (line.strip() for comment in swift_comments.scan(source) if not comment.directive
             for line in comment.text.splitlines())
    return list(dict.fromkeys(line for line in lines if line))


def load_swift_comments():
    folder = str(Path(__file__).resolve().parent)
    if folder not in sys.path:
        sys.path.insert(0, folder)
    import swift_comments  # noqa: PLC0415 - load only when a file can have a comment.
    return swift_comments


def session_comments(root, relative, lines):
    """Return the comment lines that this session added to a file and that the file still has."""
    source = (root / relative).read_text(errors="replace")
    if not lines or ("//" not in source and "/*" not in source):
        return []
    present = set(comment_lines(load_swift_comments(), source))
    return [line for line in lines if line in present]


def screen_text_notes(root, edits):
    """Report screen text that this edit adds and that breaks a screen text rule (DESIGN.md section 1)."""
    pages = [(relative, added) for relative, added, _ in edits if added and relative.endswith(".xcstrings")]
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
            if linted_swift(relative):
                for line in session_comments(root, relative, state["comments"].get(relative, [])):
                    findings.append(shorten(f"{relative}: Swift comment (docs/adr/0001-no-code-comments.md): {line}",
                                            LINE_LIMIT))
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
        digests = {finding: hashlib.sha256(finding.encode()).hexdigest() for finding in findings}
        fresh = [finding for finding in findings if digests[finding] not in state["reported"]]
        if not fresh:
            return
        state["reported"].extend(digests[finding] for finding in fresh)
    emit({"decision": "block", "reason": "Review the files that this session edited before you finish. "
          "Fix each item, or state why it is intended:\n" + "\n".join(fresh)})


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
