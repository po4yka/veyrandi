"""Select and group the Swift files for semantic analysis, then verify complete coverage."""
import os
import pathlib
import shlex
import subprocess
import tempfile
import textwrap
import time
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
SCOPE = ROOT / "tools/analysis_scope.py"
VERIFY = ROOT / "tools/verify-analysis.py"
GROUPS = ROOT / "tools/run-analysis-groups.sh"
# Global hooks, signing, or templates on the host must not change the test repositories.
GIT_ENVIRONMENT = dict(os.environ, GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1")


class AnalysisScopeTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory(prefix="analysis scope ")
        self.root = pathlib.Path(self.directory.name).resolve() / "repo"
        self.output = pathlib.Path(self.directory.name).resolve() / "scope"
        for name in ("App/App.swift", "Sources/Core/A.swift", "Sources/Core/B.swift",
                     "Tests/ATests.swift", "UITests/UI.swift", "docs/notes.md", "Package.swift"):
            self.write(name, f"// {name}\n")
        self.git("init", "-q", "-b", "main")
        self.git("add", ".")
        self.git("-c", "user.name=Test", "-c", "user.email=test@example.com",
                 "commit", "-q", "-m", "base")

    def tearDown(self):
        self.directory.cleanup()

    def write(self, name, text):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)

    def git(self, *arguments):
        subprocess.run(["git", *arguments], cwd=self.root, check=True, capture_output=True,
                       env=GIT_ENVIRONMENT)

    def commit(self, message):
        self.git("add", "-A")
        self.git("-c", "user.name=Test", "-c", "user.email=test@example.com",
                 "commit", "-q", "-m", message)

    def scope(self, *arguments):
        return subprocess.run(["python3", str(SCOPE), "--root", str(self.root),
                               "--output", str(self.output), *arguments],
                              capture_output=True, text=True, check=False, env=GIT_ENVIRONMENT)

    def selected(self):
        return sorted(pathlib.Path(line).relative_to(self.root).as_posix()
                      for line in (self.output / "expected.txt").read_text().splitlines())

    def groups(self):
        return sorted(self.output.glob("group-*.txt"))

    def test_full_scope_splits_every_file_into_balanced_groups(self):
        result = self.scope("--groups", "2")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.selected(), ["App/App.swift", "Sources/Core/A.swift",
                                           "Sources/Core/B.swift", "Tests/ATests.swift",
                                           "UITests/UI.swift"])
        grouped = [path.read_text().splitlines() for path in self.groups()]
        self.assertEqual([len(lines) for lines in grouped], [3, 2])
        everything = sorted(line for lines in grouped for line in lines)
        self.assertEqual(everything, sorted((self.output / "expected.txt").read_text().splitlines()))
        self.assertTrue(all(pathlib.Path(line).is_absolute() for line in everything))
        self.assertIn("5 of 5", result.stdout)

    def test_more_groups_than_files_makes_no_empty_group(self):
        result = self.scope("--groups", "9")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len(self.groups()), 5)

    def test_changed_scope_selects_changed_inventory_files_only(self):
        self.git("checkout", "-q", "-b", "feature")
        self.write("Sources/Core/A.swift", "// changed\n")
        self.git("mv", "Sources/Core/B.swift", "Sources/Core/Renamed.swift")
        self.git("rm", "-q", "UITests/UI.swift")
        self.write("docs/notes.md", "changed\n")
        self.commit("feature")
        self.write("Tests/ATests.swift", "// uncommitted\n")
        self.write("App/New.swift", "// untracked\n")
        result = self.scope("--groups", "4", "--changed-since", "main")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.selected(), ["App/New.swift", "Sources/Core/A.swift",
                                           "Sources/Core/Renamed.swift", "Tests/ATests.swift"])
        self.assertIn("4 of 5", result.stdout)

    def test_changed_scope_uses_the_merge_base(self):
        self.git("checkout", "-q", "-b", "feature")
        self.write("Sources/Core/A.swift", "// feature\n")
        self.commit("feature")
        self.git("checkout", "-q", "main")
        self.write("App/App.swift", "// main moved on\n")
        self.commit("main")
        self.git("checkout", "-q", "feature")
        result = self.scope("--groups", "4", "--changed-since", "main")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.selected(), ["Sources/Core/A.swift"])

    def test_removed_analysis_input_selects_every_file(self):
        self.write("Tests/.swiftlint.yml", "included: []")
        self.commit("nested rules")
        self.git("checkout", "-q", "-b", "feature")
        self.git("mv", "Tests/.swiftlint.yml", "old-rules.yml")
        for action in ("rename", "delete"):
            with self.subTest(action=action):
                if action == "delete":
                    self.git("rm", "-f", "old-rules.yml")
                result = self.scope("--groups", "2", "--changed-since", "main")
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertIn("Tests/.swiftlint.yml", result.stdout)
                self.assertEqual(len(self.selected()), 5)

    def test_changed_analysis_input_selects_every_file(self):
        for name in ("Tests/.swiftlint.yml", "project.yml", "Package.swift",
                     "Veyrandi.xcworkspace/xcshareddata/swiftpm/Package.resolved",
                     "Veyrandi.xcodeproj/project.pbxproj", "config/Debug.xcconfig",
                     ".github/workflows/ci.yml", "tools/analyze.sh", "tools/run-analysis-groups.sh",
                     "tools/analysis_platforms.py", "tools/analysis_compiler.py"):
            with self.subTest(name=name):
                self.git("checkout", "-q", "-B", "feature", "main")
                self.write(name, "changed\n")
                self.commit(name)
                result = self.scope("--groups", "2", "--changed-since", "main")
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(len(self.selected()), 5)
                self.assertIn(name, result.stdout)

    def test_changed_scope_keeps_file_names_that_git_quotes(self):
        self.git("checkout", "-q", "-b", "feature")
        self.write("Sources/Core/Währung.swift", "// committed\n")
        self.write("Sources/Core/Tab\tName.swift", "// committed\n")
        self.commit("names")
        self.write("App/Ünt.swift", "// untracked\n")
        result = self.scope("--groups", "2", "--changed-since", "main")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len(self.selected()), 3, result.stdout)

    def test_no_changed_swift_file_selects_nothing(self):
        self.git("checkout", "-q", "-b", "feature")
        self.write("docs/notes.md", "changed\n")
        self.commit("docs")
        result = self.scope("--groups", "4", "--changed-since", "main")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((self.output / "expected.txt").read_text(), "")
        self.assertEqual(self.groups(), [])
        self.assertIn("0 of 5", result.stdout)

    def test_unknown_revision_fails(self):
        result = self.scope("--groups", "2", "--changed-since", "missing-branch")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("missing-branch", result.stderr)

    def test_group_count_must_be_positive_and_bounded(self):
        for count in ("0", "65"):
            with self.subTest(count=count):
                result = self.scope("--groups", count)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("--groups", result.stderr)

    def test_option_like_revision_is_not_a_git_option(self):
        result = self.scope("--groups", "2", "--changed-since=--output=/tmp/x")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("--output=/tmp/x", result.stderr)


class GroupedCoverageTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory(prefix="grouped coverage ")
        self.root = pathlib.Path(self.directory.name).resolve()
        (self.root / "Sources").mkdir()
        self.files = [self.root / f"Sources/File{index}.swift" for index in range(3)]
        for path in self.files:
            path.write_text("struct File {}\n")
        self.log = self.root / "compiler.log"
        self.log.write_text("/toolchain/usr/bin/swiftc -c "
                            + " ".join(shlex.quote(str(path)) for path in self.files) + "\n")

    def tearDown(self):
        self.directory.cleanup()

    def verify(self, logs, expected=None):
        command = ["python3", str(VERIFY), str(self.log), "--root", str(self.root)]
        for index, text in enumerate(logs):
            path = self.root / f"analyze-{index}.log"
            path.write_text(text)
            command += ["--analyzer-log", str(path)]
        if expected is not None:
            listing = self.root / "expected.txt"
            listing.write_text("".join(f"{path}\n" for path in expected))
            command += ["--expected-files", str(listing)]
        return subprocess.run(command, capture_output=True, text=True, check=False)

    @staticmethod
    def done(count):
        return f"Done analyzing! Found 0 violations, 0 serious in {count} files.\n"

    def test_group_logs_must_cover_every_file_together(self):
        complete = self.verify([self.done(2), self.done(1)])
        self.assertEqual(complete.returncode, 0, complete.stderr)
        short = self.verify([self.done(2), self.done(0)])
        self.assertNotEqual(short.returncode, 0)
        self.assertIn("did not cover", short.stderr)

    def test_split_runs_in_one_log_are_added(self):
        result = self.verify([self.done(1) + self.done(2)])
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_changed_scope_counts_only_expected_files(self):
        subset = self.verify([self.done(1)], expected=self.files[:1])
        self.assertEqual(subset.returncode, 0, subset.stderr)
        too_many = self.verify([self.done(3)], expected=self.files[:1])
        self.assertNotEqual(too_many.returncode, 0)

    def test_empty_scope_needs_no_analyzer_log(self):
        result = self.verify([], expected=[])
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("No first-party Swift file needs semantic analysis", result.stdout)

    def test_host_only_target_needs_no_ios_compiler_invocation(self):
        tool = self.root / "Sources/VeyrandiCLI/Main.swift"
        tool.parent.mkdir(parents=True)
        tool.write_text("struct Tool {}\n")
        result = self.verify([])
        self.assertEqual(result.returncode, 0, result.stderr)
        other = self.root / "Sources/Shared/Value.swift"
        other.parent.mkdir(parents=True)
        other.write_text("struct Value {}\n")
        missing = self.verify([])
        self.assertNotEqual(missing.returncode, 0)
        self.assertIn("Value.swift", missing.stderr)

    def test_diagnostic_in_any_group_fails(self):
        result = self.verify([self.done(2), "File2.swift:1:1: error: Unused Import\n" + self.done(1)])
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("diagnostics", result.stderr)


class AnalysisGroupRunnerTests(unittest.TestCase):
    """Run analyzer groups in parallel through a stand-in analyzer command."""

    def setUp(self):
        self.directory = tempfile.TemporaryDirectory(prefix="analysis groups ")
        self.root = pathlib.Path(self.directory.name).resolve()
        self.scope = self.root / "scope"
        self.scope.mkdir()
        (self.scope / "expected.txt").write_text("")
        self.analyzer = self.root / "fake-swiftlint"
        # Prints its pid, then fails at once for a FAIL file or waits for a SLOW file.
        self.analyzer.write_text(textwrap.dedent("""\
            #!/bin/bash
            echo "pid $$"
            for path in "$@"; do
                case "$path" in
                    *FAIL*) echo "$path:1:1: error: Unused Import Violation"; exit 2 ;;
                    *SLOW*) sleep 300 ;;
                esac
            done
            echo "Done analyzing! Found 0 violations, 0 serious in $(( $# - 4 )) files."
        """))
        self.analyzer.chmod(0o755)

    def tearDown(self):
        self.directory.cleanup()

    def group(self, index, *names):
        (self.scope / f"group-{index}.txt").write_text("".join(f"/src/{name}\n" for name in names))

    def run_groups(self, timeout=30):
        return subprocess.run([str(GROUPS), str(self.scope), str(self.root / "build.log")],
                              capture_output=True, text=True, check=False, timeout=timeout,
                              env=dict(os.environ, VEYRANDI_SWIFTLINT=str(self.analyzer)))

    @staticmethod
    def alive(pid):
        try:
            os.kill(pid, 0)
        except ProcessLookupError:
            return False
        return True

    def test_groups_write_one_log_each(self):
        self.group(0, "A.swift", "B.swift")
        self.group(1, "C.swift")
        result = self.run_groups()
        self.assertEqual(result.returncode, 0, result.stderr)
        logs = sorted(path.name for path in self.scope.parent.glob("analyze-*.log"))
        self.assertEqual(logs, ["analyze-0.log", "analyze-1.log"])
        self.assertIn("in 2 files", (self.root / "analyze-0.log").read_text())

    def test_every_failed_group_is_reported(self):
        self.group(0, "FAIL0.swift")
        self.group(1, "A.swift")
        self.group(2, "FAIL2.swift")
        result = self.run_groups()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("FAIL0.swift", result.stdout)
        self.assertIn("FAIL2.swift", result.stdout)

    def test_interrupt_stops_running_analyzers(self):
        self.group(0, "SLOW.swift")
        self.group(1, "SLOW.swift")
        process = subprocess.Popen([str(GROUPS), str(self.scope), str(self.root / "build.log")],
                                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                                   env=dict(os.environ, VEYRANDI_SWIFTLINT=str(self.analyzer)))
        pids = []
        deadline = time.monotonic() + 10
        while len(pids) < 2 and time.monotonic() < deadline:
            pids = [int(line.split()[1]) for path in self.root.glob("analyze-*.log")
                    for line in path.read_text().splitlines() if line.startswith("pid ")]
            time.sleep(0.05)
        self.assertEqual(len(pids), 2, "both analyzers must start")
        process.terminate()
        process.wait(timeout=10)
        deadline = time.monotonic() + 5
        while any(self.alive(pid) for pid in pids) and time.monotonic() < deadline:
            time.sleep(0.05)
        self.assertFalse([pid for pid in pids if self.alive(pid)], "analyzers must stop with the runner")

    def test_no_group_runs_nothing(self):
        result = self.run_groups()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(list(self.root.glob("analyze-*.log")), [])


class AnalyzeCommandTests(unittest.TestCase):
    def test_changed_scope_without_revision_stops_before_tools(self):
        for arguments in (["--changed-since"], ["--changed-since", "main", "extra"]):
            with self.subTest(arguments=arguments):
                result = subprocess.run(["bash", str(ROOT / "tools/analyze.sh"), *arguments],
                                        capture_output=True, text=True, check=False)
                self.assertEqual(result.returncode, 2)
                self.assertIn("Usage: ./tools/analyze.sh [--changed-since REVISION]", result.stderr)
                self.assertEqual(result.stdout, "")

    def test_an_invalid_part_stops_before_the_build(self):
        for arguments in (["--platform", "ios", "--shard", "5/4"], ["--platform", "ios", "--shard", "0/4"],
                          ["--platform", "ios", "--shard", "1/17"], ["--platform", "ios", "--shard"],
                          ["--platform", "ios", "--shard", "1/18446744073709551632"],
                          ["--platform", "ios", "--shard", "9223372036854775808/4"],
                          ["--shard", "1/4"], ["--changed-since", "main", "--shard", "1/4"]):
            with self.subTest(arguments=arguments):
                result = subprocess.run(["bash", str(ROOT / "tools/analyze.sh"), *arguments],
                                        capture_output=True, text=True, check=False)
                self.assertEqual(result.returncode, 2)
                self.assertIn("--platform ios|host [--shard INDEX/COUNT]", result.stderr)
                self.assertEqual(result.stdout, "")

    def test_a_changed_part_of_one_platform_passes_the_argument_check(self):
        for arguments in (["--platform", "ios", "--shard", "1/2", "--changed-since", "main"],
                          ["--changed-since", "main", "--platform", "ios"]):
            with self.subTest(arguments=arguments):
                result = subprocess.run(["bash", str(ROOT / "tools/analyze.sh"), *arguments],
                                        capture_output=True, text=True, check=False,
                                        env={**os.environ, "PATH": "/usr/bin:/bin"})
                self.assertEqual(result.returncode, 1)
                self.assertIn("Use SwiftLint 0.65.1", result.stderr)
                self.assertNotIn("Usage:", result.stderr)

    def test_a_repeated_option_stops_before_tools(self):
        for arguments in (["--platform", "ios", "--platform", "host"],
                          ["--changed-since", "a", "--changed-since", "b"],
                          ["--platform", "ios", "--shard", "1/2", "--shard", "2/2"]):
            with self.subTest(arguments=arguments):
                result = subprocess.run(["bash", str(ROOT / "tools/analyze.sh"), *arguments],
                                        capture_output=True, text=True, check=False)
                self.assertEqual(result.returncode, 2)
                self.assertIn("Usage: ./tools/analyze.sh", result.stderr)


if __name__ == "__main__":
    unittest.main()


class AnalysisHostContextCommandTests(unittest.TestCase):
    def test_analysis_captures_fresh_host_test_context_before_semantic_groups(self):
        import shutil
        with tempfile.TemporaryDirectory(prefix='host analysis command ') as temporary:
            root = pathlib.Path(temporary)
            (root / 'tools').mkdir(); (root / 'bin').mkdir()
            shutil.copy(ROOT / 'tools/analyze.sh', root / 'tools/analyze.sh')
            (root / 'tools/run-analysis-groups.sh').write_text(
                '#!/bin/bash\necho groups >> "$COMMAND_LOG"\n')
            (root / 'tools/run-analysis-groups.sh').chmod(0o755)
            for name, body in {
                'swiftlint': "echo 0.65.1\n",
                'python3': 'exit 0\n',
                'xcodebuild': 'echo ios >> "$COMMAND_LOG"\n',
                'swift': ('echo "host $*" >> "$COMMAND_LOG"\n'
                          'printf "swiftc -module-name Vey"\n'
                          'echo "asset diagnostic" >&2\n'
                          'echo "randiCLI"\n'),
            }.items():
                tool = root / 'bin' / name
                tool.write_text('#!/bin/bash\n' + body); tool.chmod(0o755)
            commands = root / 'commands.txt'
            result = subprocess.run(
                ['bash', str(root / 'tools/analyze.sh')], capture_output=True, text=True,
                env=dict(os.environ, PATH=str(root / 'bin') + os.pathsep + os.environ['PATH'],
                         COMMAND_LOG=str(commands), VEYRANDI_ANALYSIS_OUTPUT_ROOT=str(root / 'private cache')))
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            recorded = commands.read_text().splitlines()
            host = [line for line in recorded if line.startswith('host ')]
            self.assertEqual(len(host), 1, 'macOS-only test declarations need a real fresh host build.')
            self.assertLess(recorded.index(host[0]), recorded.index('groups'))
            for argument in ['build', '--build-tests', '--verbose', '--jobs 4', '--force-resolved-versions',
                             '-Xswiftc -warnings-as-errors', '--scratch-path']:
                self.assertIn(argument, host[0])
            self.assertIn('static-analysis.', host[0])
            self.assertIn(str(root / 'private cache'), host[0])
            log = next((root / 'private cache').glob('static-analysis.*/host-build.log'))
            self.assertIn('swiftc -module-name VeyrandiCLI', log.read_text().splitlines())
            self.assertIn('asset diagnostic', log.read_text().splitlines())
            commands.write_text('')
            (root / 'tools/run-analysis-groups.sh').write_text(
                '#!/bin/bash\necho groups >> "$COMMAND_LOG"\nexit 7\n')
            failed = subprocess.run(
                ['bash', str(root / 'tools/analyze.sh')], capture_output=True, text=True,
                env=dict(os.environ, PATH=str(root / 'bin') + os.pathsep + os.environ['PATH'],
                         COMMAND_LOG=str(commands)))
            self.assertNotEqual(failed.returncode, 0)
            self.assertEqual(commands.read_text().splitlines().count('groups'), 2,
                             'Both verified platform groups must report even if the first fails.')
