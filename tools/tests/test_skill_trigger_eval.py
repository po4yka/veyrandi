"""Skill trigger eval: the command, the stream-json parser, and the scoring, with fixture events and no claude run."""
import contextlib
import io
import json
import sys
import tempfile
import unittest
import unittest.mock
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
import skill_trigger_eval as evals  # noqa: E402

WORKTREE = "/tmp/veyrandi-skill-eval-t/wt"
INIT = {"type": "system", "subtype": "init", "model": "claude-test", "skills": ["design-review", "ios-motion-review"],
        "slash_commands": ["swiftui-pro"]}


def partial_tool(index, tool_id, name, data):
    """The stream events of one tool_use block, with its input split over two deltas."""
    raw = json.dumps(data)
    return [
        {"type": "stream_event", "event": {"type": "content_block_start", "index": index,
                                           "content_block": {"type": "tool_use", "id": tool_id, "name": name}}},
        {"type": "stream_event", "event": {"type": "content_block_delta", "index": index,
                                           "delta": {"type": "input_json_delta", "partial_json": raw[:5]}}},
        {"type": "stream_event", "event": {"type": "content_block_delta", "index": index,
                                           "delta": {"type": "input_json_delta", "partial_json": raw[5:]}}},
        {"type": "stream_event", "event": {"type": "content_block_stop", "index": index}},
    ]


MESSAGE_STOP = {"type": "stream_event", "event": {"type": "message_stop"}}


def feed(events):
    """Feed events until the run is decided; return the run and how many events it read."""
    run = evals.Run(WORKTREE)
    for count, event in enumerate(events, 1):
        if run.feed(event):
            return run, count
    return run, len(events)


class CommandTests(unittest.TestCase):
    def test_the_command_streams_tool_events_with_only_read_tools_and_no_bypass(self):
        cmd = evals.command("Review the screen")
        self.assertEqual(cmd[:3], ["claude", "-p", "Review the screen"])
        for flag in ("--verbose", "--include-partial-messages", "--strict-mcp-config"):
            self.assertIn(flag, cmd)
        self.assertEqual(cmd[cmd.index("--output-format") + 1], "stream-json")
        self.assertEqual(cmd[cmd.index("--tools") + 1], "Skill,Read,Glob,Grep")
        self.assertEqual(cmd[cmd.index("--allowedTools") + 1], "Skill,Read,Glob,Grep")
        self.assertNotIn("--model", cmd)
        text = " ".join(cmd)
        for unsafe in ("dangerously", "bypass", "acceptEdits", "--permission-mode"):
            self.assertNotIn(unsafe, text)
        self.assertEqual(evals.command("q", "sonnet")[-2:], ["--model", "sonnet"])

    def test_the_environment_drops_claudecode_only(self):
        self.assertEqual(evals.environment({"CLAUDECODE": "1", "PATH": "/bin"}), {"PATH": "/bin"})


class ParserTests(unittest.TestCase):
    def test_a_skill_load_from_partial_events_decides_the_run_at_the_end_of_its_turn(self):
        tool = partial_tool(1, "t1", "Skill", {"skill": "design-review"})
        run, count = feed([INIT, *tool, MESSAGE_STOP, {"type": "result", "total_cost_usd": 0.1}])
        self.assertEqual(run.loads, ["design-review"])
        self.assertEqual((run.stop, count), ("loaded", 6))
        self.assertEqual(run.menu, ["design-review", "ios-motion-review", "swiftui-pro"])
        self.assertEqual(run.model, "claude-test")

    def test_reads_of_skill_files_name_project_and_user_skills_and_other_reads_continue(self):
        cases = [
            (f"{WORKTREE}/.agents/skills/ios-motion-review/SKILL.md", ["ios-motion-review"]),
            (f"{WORKTREE}/.claude/skills/design-review/SKILL.md", ["design-review"]),
            ("/Users/me/.claude/skills/design-taste-frontend/SKILL.md", ["user:design-taste-frontend"]),
            (f"{WORKTREE}/DESIGN.md", []),
        ]
        for path, loads in cases:
            with self.subTest(path=path):
                run, _ = feed([INIT, *partial_tool(0, "r", "Read", {"file_path": path}), MESSAGE_STOP])
                self.assertEqual(run.loads, loads)
                self.assertEqual(run.stop, "loaded" if loads else None)

    def test_another_tool_stops_the_run_at_its_start(self):
        tool = partial_tool(0, "g", "Glob", {"pattern": "*"})
        run, count = feed([INIT, *tool, MESSAGE_STOP])
        self.assertEqual((run.loads, run.stop, count), ([], "tool Glob", 2))

    def test_an_answer_without_a_tool_stops_the_run(self):
        answer = {"type": "stream_event", "event": {"type": "message_delta", "delta": {"stop_reason": "end_turn"}}}
        run, _ = feed([INIT, answer, MESSAGE_STOP])
        self.assertEqual((run.loads, run.stop), ([], "answer"))

    def test_full_assistant_messages_are_read_and_a_tool_seen_twice_counts_once(self):
        message = {"type": "assistant", "message": {"content": [
            {"type": "tool_use", "id": "t1", "name": "Skill", "input": {"skill": "design-review"}}]}}
        run, _ = feed([INIT, message])
        self.assertEqual((run.loads, run.stop), (["design-review"], "loaded"))
        run, _ = feed([INIT, *partial_tool(0, "r", "Read", {"file_path": f"{WORKTREE}/DESIGN.md"}),
                       *partial_tool(1, "t1", "Skill", {"skill": "design-review"}), message])
        self.assertEqual(run.loads, ["design-review"])

    def test_a_result_records_the_usage(self):
        run, _ = feed([INIT, {"type": "result", "total_cost_usd": 0.25}])
        self.assertEqual((run.stop, run.cost), ("result", 0.25))


PROJECT = frozenset({"design-review", "ios-motion-review", "swiftui-pro"})
TRIGGER = {"skill": "design-review", "should_trigger": True, "query": "q"}
NOT = {"skill": "design-review", "should_trigger": False, "neighbor": "ios-motion-review", "query": "n"}


class ScoreTests(unittest.TestCase):

    def outcome(self, case, loads, menu=None):
        return evals.outcome(case, {"menu": sorted(PROJECT) if menu is None else menu, "loads": loads}, PROJECT)

    def test_should_trigger_outcomes(self):
        self.assertEqual(self.outcome(TRIGGER, ["design-review"]), "hit")
        self.assertEqual(self.outcome(TRIGGER, ["ios-motion-review", "design-review"]), "hit")
        self.assertEqual(self.outcome(TRIGGER, ["ios-motion-review"]), "miss")
        self.assertEqual(self.outcome(TRIGGER, []), "miss")
        self.assertEqual(self.outcome(TRIGGER, ["user:design-taste-frontend", "design-review"]), "false route")
        self.assertEqual(self.outcome(TRIGGER, ["design:design-critique"]), "false route")

    def test_should_not_outcomes_need_the_named_neighbor(self):
        self.assertEqual(self.outcome(NOT, ["ios-motion-review"]), "hit")
        self.assertEqual(self.outcome(NOT, ["ios-motion-review", "design-review"]), "false trigger")
        self.assertEqual(self.outcome(NOT, ["swiftui-pro"]), "miss")

    def test_a_skill_missing_from_the_menu_is_not_offered(self):
        self.assertEqual(self.outcome(TRIGGER, ["design-review"], menu=["ios-motion-review"]), "not offered")
        self.assertEqual(self.outcome(NOT, ["ios-motion-review"], menu=["design-review"]), "not offered")
        self.assertEqual(evals.outcome(TRIGGER, {"menu": None, "loads": []}, PROJECT), "not offered")

    def test_the_rate_counts_offered_runs_against_the_threshold(self):
        runs = [{"case": 0, "menu": sorted(PROJECT), "loads": loads} for loads in (["design-review"], [], ["design-review"])]
        runs += [{"case": 1, "menu": [], "loads": []}]
        runs += [{"case": 2, "menu": sorted(PROJECT), "loads": loads} for loads in (["design-review"], [], [])]
        rows = evals.score([TRIGGER, TRIGGER, TRIGGER], runs, PROJECT)
        self.assertEqual([(row["verdict"], row["rate"]) for row in rows],
                         [("pass", 2 / 3), ("not offered", None), ("fail", 1 / 3)])
        self.assertEqual(rows[0]["outcomes"], ["hit", "miss", "hit"])

    def test_a_report_with_nothing_offered_has_no_result(self):
        saved = {"revision": "r", "project_skills": sorted(PROJECT), "cases": [TRIGGER],
                 "runs": [{"case": 0, "menu": None, "loads": [], "model": None, "cost_usd": None}]}
        with unittest.mock.patch("builtins.print"):
            _, status = evals.report(saved, 0.5)
        self.assertEqual(status, 1)

    def test_a_case_that_is_not_offered_does_not_fail_the_report_and_a_failed_case_does(self):
        offered = {"menu": sorted(PROJECT), "model": "m", "cost_usd": None}
        runs = [{"case": 0, "loads": ["design-review"], **offered}, {"case": 1, "loads": [], **offered, "menu": None}]
        saved = {"revision": "r", "project_skills": sorted(PROJECT), "cases": [TRIGGER, TRIGGER], "runs": runs}
        with unittest.mock.patch("builtins.print"):
            rows, status = evals.report(saved, 0.5)
            self.assertEqual(([row["verdict"] for row in rows], status), (["pass", "not offered"], 0))
            runs[1] = {"case": 1, "loads": [], **offered}
            rows, status = evals.report(saved, 0.5)
        self.assertEqual(([row["verdict"] for row in rows], status), (["pass", "fail"], 1))


class RunGateTests(unittest.TestCase):
    """run spends usage only with --spend-usage, and its worktree is outside the checkout."""

    SKILL = ["--skill", "design-review"]

    def main(self, *argv):
        stdout, stderr = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
            status = evals.main(["run", *argv])
        return status, stdout.getvalue(), stderr.getvalue()

    def test_run_without_spend_usage_starts_nothing_and_prints_the_session_count(self):
        cases = sum(case["skill"] == "design-review" for case in evals.load_cases())
        with unittest.mock.patch.object(evals.shutil, "which") as which, \
                unittest.mock.patch.object(evals, "run_once") as run_once:
            status, _, stderr = self.main(*self.SKILL)
        self.assertEqual(status, 2)
        self.assertIn(f"run starts {cases * 3} claude -p sessions", stderr)
        which.assert_not_called()
        run_once.assert_not_called()

    def test_run_with_spend_usage_passes_the_gate(self):
        with unittest.mock.patch.object(evals.shutil, "which", return_value=None):
            with self.assertRaisesRegex(SystemExit, "claude is not on PATH"):
                self.main(*self.SKILL, "--spend-usage")

    def test_the_dry_run_worktree_is_in_the_system_temporary_folder_outside_the_checkout(self):
        status, stdout, _ = self.main(*self.SKILL, "--dry-run")
        self.assertEqual(status, 0)
        worktree = Path(stdout.splitlines()[0].split()[-2])
        self.assertTrue(worktree.is_relative_to(Path(tempfile.gettempdir()).resolve()))
        self.assertFalse(worktree.is_relative_to(ROOT))
        self.assertFalse(worktree.parent.exists())


class CaseFileTests(unittest.TestCase):
    def test_cases_name_skills_of_the_overlapping_families(self):
        skills = {p.name for p in (ROOT / ".agents/skills").iterdir() if p.is_dir()}
        cases = evals.load_cases()
        self.assertTrue(cases)
        self.assertEqual(len({case["query"] for case in cases}), len(cases))
        for case in cases:
            with self.subTest(query=case["query"]):
                self.assertIn(case["skill"], skills)
                self.assertIn(case.get("neighbor", case["skill"]), skills)
                self.assertNotEqual(case.get("neighbor"), case["skill"])

    def test_a_should_not_case_without_a_neighbor_is_rejected(self):
        for case in ({"skill": "design-review", "should_trigger": False, "query": "q"},
                     {"skill": "design-review", "should_trigger": True, "neighbor": "ios-motion-review", "query": "q"}):
            with self.subTest(case=case), tempfile.NamedTemporaryFile("w", suffix=".json") as file:
                json.dump({"cases": [case]}, file)
                file.flush()
                with self.assertRaises(ValueError):
                    evals.load_cases(file.name)


if __name__ == "__main__":
    unittest.main()
