#!/usr/bin/env python3
"""Measure whether skill descriptions route owner requests to the right skill (docs/skills/trigger-evals/cases.json).

Usage:
  skill_trigger_eval.py list
  skill_trigger_eval.py run --spend-usage [--rev REV] [--skill NAME] [--runs 3] [--timeout 45] [--workers 4] [--model M]
  skill_trigger_eval.py run --dry-run [--rev REV] [--skill NAME] [--runs 3] [--model M]
  skill_trigger_eval.py score DIR [--threshold 0.5]

Advisory and owner-run: each run starts claude -p and uses the owner's usage, so check.sh and CI do not run
it. Without --spend-usage, run prints the number of claude -p sessions and starts none; only the owner gives
that flag, an agent does not. run makes a detached worktree of REV (default HEAD) in the system temporary
folder, outside the checkout, so that the project skills, plugins, hooks, and CLAUDE.md of REV load as in a
real session and the CLAUDE.md of the checkout does not. The user-level ~/.claude files still load; the
untracked files of the checkout (such as .claude/settings.local.json) and its auto memory do not. Then run
starts claude -p in that worktree for each case and run, with only the Skill, Read, Glob, and Grep tools, no
MCP server, and no permission bypass. A run stops after the first assistant turn that loads a skill, at the
first other tool, at an answer, or at --timeout, which kills its process group. run removes the worktree and
keeps runs.json and summary.json in .local-output/skill-evals/<time>: results depend on the model and
account, so they stay out of Git.

Each run reads the skill menu from its init event. A case whose skill or neighbor is not in the menu is
"not offered", not a miss. A should-trigger case hits when its skill loads; co-loading a project neighbor
is not a failure. A should-not case hits when its named neighbor loads and its skill does not. A load of a
skill outside .agents/skills (a user-level or plugin skill) is a false route. A case passes when its hit
rate over the offered runs reaches --threshold. score exits 1 when a case fails or nothing was offered;
a case that is not offered alone does not fail the run.
The script uses only the standard library.
"""
import argparse
import json
import os
import re
import shlex
import shutil
import signal
import subprocess
import sys
import tempfile
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CASES = ROOT / "docs/skills/trigger-evals/cases.json"
OUT = ROOT / ".local-output/skill-evals"
TOOLS = ("Skill", "Read", "Glob", "Grep")


def load_cases(path=CASES):
    cases = json.loads(Path(path).read_text())["cases"]
    for case in cases:
        if case["should_trigger"] == ("neighbor" in case):
            raise ValueError(f"A should-not case needs a neighbor, and only it: {case['query']}")
    return cases


def command(query, model=None):
    """The claude -p command of one run; stream-json needs --verbose, and tool events need partial messages."""
    tools = ",".join(TOOLS)
    cmd = ["claude", "-p", query, "--output-format", "stream-json", "--verbose", "--include-partial-messages",
           "--tools", tools, "--allowedTools", tools, "--strict-mcp-config"]
    return cmd + ["--model", model] if model else cmd


def environment(base=None):
    # A nested claude -p hangs while CLAUDECODE is set.
    return {key: value for key, value in (os.environ if base is None else base).items() if key != "CLAUDECODE"}


def skill_of_read(path, worktree):
    """The skill that a Read of its SKILL.md loads; a SKILL.md outside the worktree skills is "user:<name>"."""
    match = re.search(r"([^/]+)/SKILL\.md$", path)
    if not match:
        return None
    homes = (".agents/skills/", ".claude/skills/")
    if path.startswith(homes + tuple(f"{worktree}/{home}" for home in homes)):
        return match.group(1)
    return f"user:{match.group(1)}"


class Run:
    """Read the stream-json events of one run. feed() returns True when the run is decided."""

    def __init__(self, worktree):
        self.worktree = str(worktree)
        self.menu, self.model, self.loads, self.stop, self.cost = None, None, [], None, None
        self._blocks, self._seen = {}, set()

    def as_dict(self):
        return {"menu": self.menu, "model": self.model, "loads": self.loads, "stop": self.stop, "cost_usd": self.cost}

    def _tool(self, tool_id, name, data):
        if tool_id is not None and tool_id in self._seen:
            return False
        self._seen.add(tool_id)
        if name == "Skill":
            self.loads.append(str(data.get("skill", "")))
        elif name == "Read":
            skill = skill_of_read(str(data.get("file_path", "")), self.worktree)
            if skill:
                self.loads.append(skill)
        else:
            self.stop = f"tool {name}"
            return True
        return False

    def feed(self, event):
        kind = event.get("type")
        if kind == "system" and event.get("subtype") == "init":
            self.model = event.get("model")
            self.menu = sorted(set(event.get("skills") or []) | set(event.get("slash_commands") or []))
        elif kind == "stream_event":
            inner = event.get("event", {})
            step, index = inner.get("type"), inner.get("index")
            block = inner.get("content_block", {})
            if step == "content_block_start" and block.get("type") == "tool_use":
                if block.get("name") not in ("Skill", "Read"):
                    return self._tool(block.get("id"), block.get("name"), {})
                self._blocks[index] = [block.get("id"), block.get("name"), ""]
            elif step == "content_block_delta" and index in self._blocks:
                self._blocks[index][2] += inner.get("delta", {}).get("partial_json", "")
            elif step == "content_block_stop" and index in self._blocks:
                tool_id, name, raw = self._blocks.pop(index)
                try:
                    data = json.loads(raw or "{}")
                except json.JSONDecodeError:
                    data = {}
                return self._tool(tool_id, name, data)
            elif step == "message_delta" and inner.get("delta", {}).get("stop_reason") == "end_turn":
                self.stop = "answer"
                return True
            elif step == "message_stop" and self.loads:
                self.stop = "loaded"
                return True
        elif kind == "assistant":
            for item in event.get("message", {}).get("content", []):
                if item.get("type") == "tool_use" and self._tool(item.get("id"), item.get("name"), item.get("input") or {}):
                    return True
            if self.loads:
                self.stop = "loaded"
                return True
        elif kind == "result":
            self.cost = event.get("total_cost_usd")
            self.stop = self.stop or "result"
            return True
        return False


def outcome(case, run, project):
    needed = [case["skill"], *([case["neighbor"]] if "neighbor" in case else [])]
    if not run.get("menu") or any(name not in run["menu"] for name in needed):
        return "not offered"
    loads = run["loads"]
    if any(name not in project for name in loads):
        return "false route"
    if case["should_trigger"]:
        return "hit" if case["skill"] in loads else "miss"
    if case["skill"] in loads:
        return "false trigger"
    return "hit" if case["neighbor"] in loads else "miss"


def score(cases, runs, project, threshold=0.5):
    rows = []
    for index, case in enumerate(cases):
        outcomes = [outcome(case, run, project) for run in runs if run["case"] == index]
        offered = [item for item in outcomes if item != "not offered"]
        rate = offered.count("hit") / len(offered) if offered else None
        verdict = "not offered" if rate is None else ("pass" if rate >= threshold else "fail")
        rows.append({**case, "outcomes": outcomes, "rate": rate, "verdict": verdict})
    return rows


def kill(process):
    if process.poll() is None:
        try:
            os.killpg(process.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
    process.wait()


def run_once(query, worktree, timeout, model=None):
    run = Run(worktree)
    process = subprocess.Popen(command(query, model), cwd=worktree, env=environment(), stdin=subprocess.DEVNULL,
                               stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, start_new_session=True)
    fired = []
    timer = threading.Timer(timeout, lambda: (fired.append(True), kill(process)))
    timer.start()
    try:
        for line in process.stdout:
            try:
                event = json.loads(line)
            except json.JSONDecodeError:
                continue
            if run.feed(event):
                break
        run.stop = run.stop or ("timeout" if fired else "exit")
    finally:
        timer.cancel()
        kill(process)
    return run.as_dict()


def report(saved, threshold):
    rows = score(saved["cases"], saved["runs"], set(saved["project_skills"]), threshold)
    for row in rows:
        expect = "load" if row["should_trigger"] else f"-> {row['neighbor']}"
        rate = "-" if row["rate"] is None else f"{row['rate']:.2f}"
        print(f"{row['verdict']:<12} {rate:>4}  {row['skill']:<26} {expect:<22} {row['query']}")
        print(f"{'':<18}{', '.join(row['outcomes'])}")
    models = sorted({str(run["model"]) for run in saved["runs"]})
    unknown = sum(run["cost_usd"] is None for run in saved["runs"])
    print(f"Revision {saved['revision']}; model {', '.join(models)}; {unknown} of {len(saved['runs'])} runs "
          "with unknown usage (stopped early); check the plan usage in the account controls.")
    if all(row["verdict"] == "not offered" for row in rows):
        print("No case skill was in the menu, so there is no result. Check the init event in runs.json: on a "
              "200k-context model or with a full menu, Claude Code can drop skill descriptions.")
        return rows, 1
    return rows, int(any(row["verdict"] == "fail" for row in rows))


def main(argv):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("list")
    run = sub.add_parser("run")
    run.add_argument("--rev", default="HEAD")
    run.add_argument("--skill", action="append", help="run only the cases of this skill")
    run.add_argument("--runs", type=int, default=3)
    run.add_argument("--timeout", type=int, default=45, help="seconds per run")
    run.add_argument("--workers", type=int, default=4)
    run.add_argument("--model")
    run.add_argument("--threshold", type=float, default=0.5)
    run.add_argument("--dry-run", action="store_true", help="print the commands and start nothing")
    run.add_argument("--spend-usage", action="store_true", help="start the claude -p sessions on the owner's usage")
    grade = sub.add_parser("score")
    grade.add_argument("dir", type=Path)
    grade.add_argument("--threshold", type=float, default=0.5)
    args = parser.parse_args(argv)

    if args.command == "list":
        for case in load_cases():
            expect = "load" if case["should_trigger"] else f"-> {case['neighbor']}"
            print(f"{case['skill']:<26} {expect:<22} {case['query']}")
        return 0
    if args.command == "score":
        saved = json.loads((args.dir / "runs.json").read_text())
        rows, status = report(saved, args.threshold)
        (args.dir / "summary.json").write_text(json.dumps(rows, indent=2, ensure_ascii=False) + "\n")
        return status

    cases = [case for case in load_cases() if not args.skill or case["skill"] in args.skill]
    revision = subprocess.run(["git", "rev-parse", "--verify", f"{args.rev}^{{commit}}"], cwd=ROOT,
                              capture_output=True, text=True, check=True).stdout.strip()
    stamp = time.strftime("%Y%m%d-%H%M%S")
    out = OUT / stamp
    # Outside the checkout, so that Claude Code does not also load the CLAUDE.md of the checkout.
    worktree = Path(tempfile.gettempdir()).resolve() / f"veyrandi-skill-eval-{stamp}" / "wt"
    jobs = [(index, case["query"]) for index, case in enumerate(cases) for _ in range(args.runs)]
    if args.dry_run:
        print(f"Worktree: git worktree add --detach {worktree} {revision}")
        for index, query in jobs[::args.runs]:
            print(f"[{index}] x{args.runs} cwd={worktree}: {shlex.join(command(query, args.model))}")
        return 0
    if not args.spend_usage:
        print(f"run starts {len(jobs)} claude -p sessions ({len(cases)} cases x {args.runs} runs, up to "
              f"{args.timeout} s each, model {args.model or 'default'}) on the owner's usage, so it started none. "
              "The owner adds --spend-usage to start them; --dry-run prints the commands.", file=sys.stderr)
        return 2
    if not shutil.which("claude"):
        raise SystemExit("claude is not on PATH")
    out.mkdir(parents=True)
    worktree.parent.mkdir()
    try:
        subprocess.run(["git", "worktree", "add", "--detach", str(worktree), revision], cwd=ROOT, check=True)
        project = sorted(p.name for p in (worktree / ".agents/skills").iterdir() if p.is_dir())
        with ThreadPoolExecutor(max_workers=args.workers) as pool:
            results = list(pool.map(lambda job: {"case": job[0], **run_once(job[1], worktree, args.timeout, args.model)},
                                    jobs))
    finally:
        subprocess.run(["git", "worktree", "remove", "--force", str(worktree)], cwd=ROOT, check=False)
        if not any(worktree.parent.iterdir()):
            worktree.parent.rmdir()
    saved = {"revision": revision, "project_skills": project, "cases": cases, "runs": results}
    (out / "runs.json").write_text(json.dumps(saved, indent=2, ensure_ascii=False) + "\n")
    rows, status = report(saved, args.threshold)
    (out / "summary.json").write_text(json.dumps(rows, indent=2, ensure_ascii=False) + "\n")
    print(f"Saved {out}")
    return status


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
