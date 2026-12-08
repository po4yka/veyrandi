"""Keep the agent harness consistent: client command permissions, documented iOS test commands, and document links."""
import ast
import difflib
import fnmatch
import itertools
import json
import os
import pathlib
import re
import shlex
import subprocess
import tempfile
import unittest
import urllib.parse

ROOT = pathlib.Path(__file__).resolve().parents[2]
CLAUDE_SETTINGS = ".claude/settings.json"
CODEX_RULES = ".codex/rules/veyrandi.rules"

# Each intended difference between the two allowlists: a regular expression over the probe command, and its reason.
CLAUDE_ONLY = {
    r"^(build-gate -- (mise exec -- )?)?\./tools/[\w-]+\.py( |$)": (
        "the Claude glob ./tools/* also matches executable Python tools; the documents run Python tools as "
        "`python3 tools/<name>.py`, which both clients allow"
    ),
}
CODEX_ONLY = {}

COMMAND_DOCUMENT_GLOBS = ("AGENTS.md", "CLAUDE.md", "README.md", "docs/**/*.md", ".agents/skills/**/*.md", ".claude/plugins/**/*.md")
COMMAND_DOCUMENT_EXCLUSIONS = {
    "docs/research/": "research notes quote commands from other projects and past states",
    "docs/setup-validation.md": "a historical record that keeps each command as it ran",
}
SAMPLE_LANE = "ui"
LANE_TARGETS = {
    "unit": "VeyrandiCoreTests",
    "ui": "VeyrandiUITests",
    "large-text": "VeyrandiUITests",
    "e2e": "VeyrandiE2ETests",
    "snapshot": "VeyrandiSnapshotTests",
}
RUN_TESTS = "docs/testing.md#run-tests"

LINK_DOCUMENT_GLOBS = (
    "AGENTS.md", "CLAUDE.md", "README.md", "docs/agent-workflow.md", "docs/testing.md",
    "docs/development-workflow.md", "docs/skills.md", ".agents/skills/*/SKILL.md",
    ".claude/plugins/veyrandi-automation/agents/*.md",
)

FENCE = re.compile(r"^\s*(`{3,}|~{3,})")
CODE_SPAN = re.compile(r"`((?:[^`\n]|\n(?![ \t]*\n))+)`")
SCRIPT = re.compile(r"(?<![\w/.-])(?:\./)?tools/test-ios\.sh(?![\w.-])")
INLINE_LINK = re.compile(r"\[(?:[^\[\]]|\[[^\]]*\])*\]\(\s*(<[^>]*>|[^\s)]+)(?:\s+(?:\"[^\"]*\"|'[^']*'))?\s*\)")
REFERENCE_LINK = re.compile(r"^ {0,3}\[[^\]]+\]:\s*(<[^>]*>|\S+)", re.M)
HEADING = re.compile(r"^ {0,3}#{1,6}[ \t]+(.*?)[ \t]*#*[ \t]*$", re.M)
HTML_ANCHOR = re.compile(r"<a\s+(?:name|id)=\"([^\"]+)\"")
SCHEME = re.compile(r"[A-Za-z][A-Za-z0-9+.-]*:")


def documents(root, patterns, exclusions=()):
    found = set()
    for pattern in patterns:
        found.update(path for path in root.glob(pattern) if path.is_file())
    relative = sorted(path.relative_to(root).as_posix() for path in found)
    return [path for path in relative if not any(path.startswith(prefix) for prefix in exclusions)]


def line_of(text, needle):
    index = text.find(needle)
    return text.count("\n", 0, index) + 1 if index >= 0 else 1


def claude_patterns(root):
    text = (root / CLAUDE_SETTINGS).read_text()
    allow = json.loads(text)["permissions"]["allow"]
    return [(line_of(text, json.dumps(entry)), entry[5:-1]) for entry in allow if entry.startswith("Bash(") and entry.endswith(")")]


def codex_prefixes(root):
    tree = ast.parse((root / CODEX_RULES).read_text(), CODEX_RULES)
    names = {}

    def value(node):
        if isinstance(node, ast.Name):
            return names[node.id]
        if isinstance(node, ast.List):
            return [value(element) for element in node.elts]
        return ast.literal_eval(node)

    prefixes = []
    for node in tree.body:
        if isinstance(node, ast.Assign):
            names[node.targets[0].id] = value(node.value)
        elif isinstance(node, ast.Expr) and isinstance(node.value, ast.Call) and node.value.func.id == "prefix_rule":
            keywords = {keyword.arg: value(keyword.value) for keyword in node.value.keywords}
            if keywords.get("decision") != "allow":
                continue
            choices = [element if isinstance(element, list) else [element] for element in keywords["pattern"]]
            prefixes.extend((node.lineno, prefix) for prefix in itertools.product(*choices))
    return prefixes


REFUSED_COMMANDS = {
    "deny": ("axe agent", "axe agent run", "openspec validate", "npx openspec list"),
    "ask": ("git push --force origin main", "git push -f origin main", "git push --force-with-lease"),
}
CODEX_DECISION = {"deny": "forbidden", "ask": "prompt"}


def codex_refusals(root):
    tree = ast.parse((root / CODEX_RULES).read_text(), CODEX_RULES)
    rules = []
    for node in tree.body:
        if isinstance(node, ast.Expr) and isinstance(node.value, ast.Call) and node.value.func.id == "prefix_rule":
            keywords = {keyword.arg: keyword.value for keyword in node.value.keywords}
            decision = ast.literal_eval(keywords["decision"])
            if decision == "allow":
                continue
            pattern = ast.literal_eval(keywords["pattern"])
            choices = [element if isinstance(element, list) else [element] for element in pattern]
            rules.extend((decision, list(prefix)) for prefix in itertools.product(*choices))
    return rules


def codex_decision(rules, command):
    words = command.split()
    found = {decision for decision, prefix in rules if words[:len(prefix)] == prefix}
    return "forbidden" if "forbidden" in found else ("prompt" if "prompt" in found else "allow")


def claude_decision(root, command):
    permissions = json.loads((root / CLAUDE_SETTINGS).read_text())["permissions"]
    for kind in ("deny", "ask"):
        for entry in permissions.get(kind, []):
            if entry.startswith("Bash(") and fnmatch.fnmatchcase(command, entry[5:-1]):
                return kind
    return "allow"


def python_entry_points(root):
    return sorted(
        path.name for path in (root / "tools").glob("*.py")
        if path.read_text().startswith("#!") or "__name__ == \"__main__\"" in path.read_text()
    )


def claude_probes(root, pattern):
    if "./tools/*" in pattern:
        scripts = sorted(path.name for path in (root / "tools").iterdir() if path.is_file() and os.access(path, os.X_OK))
        return [pattern.replace("./tools/*", f"./tools/{name}") for name in scripts]
    if "python3 tools/*" in pattern:
        return [pattern.replace("python3 tools/*", f"python3 tools/{name}") for name in python_entry_points(root)]
    return sample_probe(pattern)


def intended(differences, command):
    return any(re.search(expression, command) for expression in differences)


def sample_probe(pattern):
    return [pattern.replace(" *", " sample").replace("*", "")]


def permission_drift(claude, codex, probes=sample_probe):
    """Failures for commands that one client allows and the other does not; probes turns a Claude pattern into commands."""
    failures = []
    for line, pattern in claude:
        for probe in probes(pattern):
            tokens = tuple(shlex.split(probe))
            if not any(tokens[:len(prefix)] == prefix for _, prefix in codex) and not intended(CLAUDE_ONLY, probe):
                failures.append(
                    f"{CLAUDE_SETTINGS}:{line}: Claude allows `{probe}`, but {CODEX_RULES} has no prefix_rule for it. "
                    f"Add the rule, remove the Claude entry, or name the difference in CLAUDE_ONLY with its reason."
                )
    for line, prefix in codex:
        command = " ".join(prefix)
        if not any(fnmatch.fnmatchcase(f"{command} sample", pattern) for _, pattern in claude) and not intended(CODEX_ONLY, command):
            failures.append(
                f"{CODEX_RULES}:{line}: Codex allows `{command}`, but no Bash(...) entry in {CLAUDE_SETTINGS} matches it. "
                f"Add the entry, remove the rule, or name the difference in CODEX_ONLY with its reason."
            )
    return failures


def fenced_lines(text):
    """(line, text, kind) for each line; kind is "fence" for a fence marker, "code" inside a fenced block, else "prose"."""
    fence = None
    for number, line in enumerate(text.split("\n"), 1):
        marker = FENCE.match(line)
        if fence is None:
            fence = marker.group(1) if marker else None
            yield number, line, "fence" if marker else "prose"
        elif re.fullmatch(rf"\s*{re.escape(fence[0])}{{{len(fence)},}}\s*", line):
            fence = None
            yield number, line, "fence"
        else:
            yield number, line, "code"


def code_segments(text):
    """(line, code) for each fenced code line, with continuations joined, and each inline code span."""
    prose = []
    segments = []
    pending = None
    for number, line, kind in fenced_lines(text):
        prose.append(line if kind == "prose" else "")
        if kind != "code":
            if pending:
                segments.append(pending)
                pending = None
            continue
        code = line[:-1] if line.endswith("\\") else line
        pending = (pending[0], pending[1] + " " + code) if pending else (number, code)
        if not line.endswith("\\"):
            segments.append(pending)
            pending = None
    if pending:
        segments.append(pending)
    joined = "\n".join(prose)
    for match in CODE_SPAN.finditer(joined):
        segments.append((joined.count("\n", 0, match.start()) + 1, match.group(1).replace("\n", " ")))
    return segments


def test_ios_invocations(text):
    """(line, command, arguments) for each tools/test-ios.sh command; a bare script name is a reference, not a command."""
    found = []
    for line, code in code_segments(text):
        for match in SCRIPT.finditer(code):
            before = code[:match.start()].strip()
            after = re.split(r";|&&|\|\||\||\s#|\s\d?>|(?<!\()\)", code[match.end():])[0]
            if not before and not after.strip():
                continue
            try:
                arguments = sample_arguments(after)
            except ValueError:
                arguments = None
            found.append((line, " ".join(f"{before} {match.group(0)} {after}".split()), arguments))
    return found


def sample_arguments(text):
    """Replace usage placeholders with sample names: <lane> with a lane, Target with its test target, <Name> with Name."""
    text = re.sub(r"\[[^\]]*\]", "", text).replace("...", " ").replace("<Target/Class>", "Target/Class")
    arguments = [SAMPLE_LANE if argument == "<lane>" else argument for argument in shlex.split(text)]
    lane = next((argument for argument in arguments if not argument.startswith("-")), None)
    result = []
    for argument in arguments:
        segments = argument.split("/")
        if len(segments) > 1 and segments[0] in ("Target", "<Target>"):
            segments[0] = LANE_TARGETS.get(lane, segments[0])
        result.append("/".join(segment[1:-1] if segment.startswith("<") and segment.endswith(">") else segment for segment in segments))
    return result


def argument_check(arguments):
    environment = {key: value for key, value in os.environ.items() if key != "VEYRANDI_SIMULATOR_ID"}
    # A stub mise hides the Simulator of .mise.local.toml, so a valid command stops at the Simulator check
    # instead of starting a build.
    with tempfile.TemporaryDirectory() as stubs:
        stub = pathlib.Path(stubs) / "mise"
        stub.write_text("#!/bin/sh\nexit 1\n")
        stub.chmod(0o755)
        environment["PATH"] = stubs + os.pathsep + environment.get("PATH", "")
        result = subprocess.run(
            ["bash", str(ROOT / "tools/test-ios.sh"), *arguments],
            cwd=ROOT, env=environment, capture_output=True, text=True, timeout=30,
        )
    return result.returncode, result.stderr.strip()


def heading_slugs(text):
    text = re.sub(r"\A---\n.*?\n---\n", lambda match: "\n" * match.group(0).count("\n"), text, flags=re.S)
    prose = "\n".join(line for _, line in fenceless_lines(text, keep_spans=True))
    slugs = set(HTML_ANCHOR.findall(prose))
    counts = {}
    for heading in HEADING.findall(prose):
        heading = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", heading)
        heading = "".join(part if part.startswith("`") else re.sub(r"<[^>]+>", "", part) for part in re.split(r"(`[^`]*`)", heading))
        base = re.sub(r"[^\w\- ]", "", heading.lower()).replace(" ", "-")
        slugs.add(base if base not in counts else f"{base}-{counts[base]}")
        counts[base] = counts.get(base, 0) + 1
    return slugs


def fenceless_lines(text, keep_spans=False):
    """(line, text) with fenced code, and unless keep_spans also inline code spans, blanked, so that code is no link or heading."""
    for number, line, kind in fenced_lines(text):
        if kind != "prose":
            yield number, ""
        else:
            yield number, line if keep_spans else CODE_SPAN.sub(lambda match: " " * len(match.group(0)), line)


def link_failures(root, paths):
    failures = []
    slug_cache = {}
    for path in paths:
        document = root / path
        lines = list(fenceless_lines(document.read_text()))
        targets = [(number, match) for number, line in lines for match in INLINE_LINK.findall(line)]
        targets += [(number, match) for number, line in lines for match in REFERENCE_LINK.findall(line)]
        for number, target in targets:
            target = target.strip("<>")
            if SCHEME.match(target):
                continue
            file_part, _, anchor = target.partition("#")
            file_part = urllib.parse.unquote(file_part)
            resolved = document if not file_part else (root / file_part.lstrip("/") if file_part.startswith("/") else document.parent / file_part)
            resolved = resolved.resolve()
            shown = resolved.relative_to(root.resolve()).as_posix() if resolved.is_relative_to(root.resolve()) else str(resolved)
            if not resolved.exists():
                failures.append(f"{path}:{number}: link `{target}` points to {shown}, which does not exist. Fix the path or restore the file.")
                continue
            if not anchor or resolved.suffix != ".md" or resolved.is_dir():
                continue
            if resolved not in slug_cache:
                slug_cache[resolved] = heading_slugs(resolved.read_text())
            if anchor not in slug_cache[resolved]:
                close = difflib.get_close_matches(anchor, sorted(slug_cache[resolved]), n=1)
                hint = f"Use `#{close[0]}`" if close else "Link to an existing heading"
                failures.append(
                    f"{path}:{number}: link `{target}` names `#{anchor}`, but no heading in {shown} has that GitHub slug. "
                    f"{hint}, or restore the heading."
                )
    return failures


class HarnessConsistencyTests(unittest.TestCase):
    def test_both_clients_allow_the_same_commands(self):
        failures = permission_drift(claude_patterns(ROOT), codex_prefixes(ROOT), lambda pattern: claude_probes(ROOT, pattern))
        self.assertEqual([], failures, "\n" + "\n".join(failures))

    def test_both_clients_refuse_and_prompt_for_the_same_commands(self):
        rules = codex_refusals(ROOT)
        failures = []
        for kind, commands in REFUSED_COMMANDS.items():
            for command in commands:
                if claude_decision(ROOT, command) != kind:
                    failures.append(f"{CLAUDE_SETTINGS}: `{command}` is not in permissions.{kind}.")
                if codex_decision(rules, command) != CODEX_DECISION[kind]:
                    failures.append(f"{CODEX_RULES}: `{command}` is not `{CODEX_DECISION[kind]}`.")
        for command in ("axe describe-ui --agent", "./tools/openspec.sh list --json", "git push origin main"):
            if claude_decision(ROOT, command) != "allow" or codex_decision(rules, command) != "allow":
                failures.append(f"`{command}` must stay allowed in both clients.")
        self.assertEqual([], failures, "\n" + "\n".join(failures))

    def test_each_script_that_the_codex_rules_name_exists(self):
        failures = [
            f"{CODEX_RULES}:{line}: `{token}` does not exist. Remove it from the rule or restore the script."
            for line, prefix in codex_prefixes(ROOT) for token in prefix
            if "tools/" in token and not (ROOT / token).is_file()
        ]
        self.assertEqual([], failures, "\n" + "\n".join(failures))

    def test_documented_ios_test_commands_pass_the_argument_check(self):
        script = (ROOT / "tools/test-ios.sh").read_text()
        guard = script.find("${VEYRANDI_SIMULATOR_ID:?")
        work = min(script.find(word) for word in ("python3 tools/", "xcodebuild", "xcrun"))
        if guard < 0 or work < guard:
            self.fail(
                f"tools/test-ios.sh:{script.count(chr(10), 0, max(work, 0)) + 1}: the script starts work before it checks "
                f"VEYRANDI_SIMULATOR_ID, so this check would build and test. Keep the Simulator check before all work, "
                f"or give this test another stop point."
            )
        results = {}
        failures = []
        for path in documents(ROOT, COMMAND_DOCUMENT_GLOBS, COMMAND_DOCUMENT_EXCLUSIONS):
            for line, command, arguments in test_ios_invocations((ROOT / path).read_text()):
                if arguments is None:
                    failures.append(f"{path}:{line}: `{command}` has unbalanced quotes. Quote each argument completely.")
                    continue
                if tuple(arguments) not in results:
                    results[tuple(arguments)] = argument_check(arguments)
                status, stderr = results[tuple(arguments)]
                if status == 2 or "VEYRANDI_SIMULATOR_ID" not in stderr:
                    reason = stderr.splitlines()[-1] if stderr else "no message"
                    failures.append(
                        f"{path}:{line}: `{command}` fails the argument check of tools/test-ios.sh "
                        f"(exit {status}: {reason}). Write `./tools/test-ios.sh <lane> Target/Class[/method]` "
                        f"or `./tools/test-ios.sh --full <lane>`; {RUN_TESTS} owns the lanes."
                    )
        self.assertTrue(results, "No tools/test-ios.sh command was found; the document scan is broken.")
        self.assertEqual([], failures, "\n" + "\n".join(failures))

    def test_document_links_and_anchors_resolve(self):
        failures = link_failures(ROOT, documents(ROOT, LINK_DOCUMENT_GLOBS))
        self.assertEqual([], failures, "\n" + "\n".join(failures))


class HarnessCheckDetectionTests(unittest.TestCase):
    def test_a_command_that_only_one_client_allows_fails(self):
        failures = permission_drift([(1, "tool *")], [(2, ("git",))])
        self.assertEqual(2, len(failures))
        self.assertIn(f"{CLAUDE_SETTINGS}:1: Claude allows `tool sample`", failures[0])
        self.assertIn(f"{CODEX_RULES}:2: Codex allows `git`", failures[1])

    def test_a_lane_without_filters_fails_and_a_usage_template_passes(self):
        self.assertEqual(2, argument_check(sample_arguments(" ui"))[0])
        self.assertEqual(["ui", "VeyrandiUITests/Class"], sample_arguments(" <lane> <Target/Class> ..."))
        status, stderr = argument_check(sample_arguments(" ui VeyrandiUITests/Class[/method] ..."))
        self.assertEqual(1, status)
        self.assertIn("VEYRANDI_SIMULATOR_ID", stderr)

    def test_the_scan_finds_commands_in_code_only(self):
        text = (
            "Run `./tools/test-ios.sh ui` now.\n\n````bash\nbuild-gate -- ./tools/test-ios.sh \\\n  --full all\n```\n````\n"
            "`tools/test-ios.sh` runs lanes.\n\n- Item\n\n      ```\n      ./tools/test-ios.sh unit \"VeyrandiCoreTests/A/b()\" 2>&1\n      ```\n"
        )
        self.assertEqual(
            [
                (4, "build-gate -- ./tools/test-ios.sh --full all", ["--full", "all"]),
                (13, './tools/test-ios.sh unit "VeyrandiCoreTests/A/b()"', ["unit", "VeyrandiCoreTests/A/b()"]),
                (1, "./tools/test-ios.sh ui", ["ui"]),
            ],
            test_ios_invocations(text),
        )

    def test_a_missing_file_or_heading_fails(self):
        with tempfile.TemporaryDirectory(prefix="veyrandi-links-") as folder:
            root = pathlib.Path(folder)
            (root / "guide.md").write_text(
                "# Run `tests` (iOS)\n\n```\n# Not a heading\n```\n"
                "[a](#run-tests-ios) [b](#not-a-heading) [c](missing.md) [d](guide.md#run-tests-ios) `[e](gone.md)`\n"
                "## `--full <lane>`\n[f](#--full-lane)\n"
            )
            failures = link_failures(root, ["guide.md"])
        self.assertEqual(2, len(failures))
        self.assertIn("guide.md:6: link `#not-a-heading`", failures[0])
        self.assertIn("guide.md:6: link `missing.md` points to missing.md", failures[1])


if __name__ == "__main__":
    unittest.main()
