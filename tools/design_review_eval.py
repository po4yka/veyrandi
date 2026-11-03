#!/usr/bin/env python3
"""Calibrate the design-reviewer agent against known-answer cases (docs/design/review-evals/cases.json).

Usage:
  design_review_eval.py list
  design_review_eval.py prepare CASE [--out DIR]
  design_review_eval.py score DIR [--min-recall 0.75]

prepare renders the case state at its defect revision and at its clean revision into DIR/a and DIR/b, in a
random order, with each page source and one review prompt per folder. key.json records which folder is
which; do not give it to the reviewer. Run the reviewer once per folder, in separate contexts, and save
its JSON findings as DIR/a.json and DIR/b.json. score reports recall on the defect folder and false
positives on the clean folder, and exits 1 when recall is below --min-recall.
"""
import argparse
import json
import random
import re
import subprocess
import sys
from pathlib import Path
from typing import Dict, List

ROOT = Path(__file__).resolve().parents[1]
CASES = ROOT / "docs/design/review-evals/cases.json"
PROMPT = """Review this mockup state as the design-reviewer agent (.claude/plugins/veyrandi-automation/agents/design-reviewer.md).
The screenshots are in this folder; page.html is the page source at the revision under review. Do not read
other revisions or Git history. Return only a JSON array of findings, each with the keys severity, state,
region, rubric (the rubric item number), problem, fix, and evidence. Return [] when there is no finding.
State: {artifact}#{hash}; index.md lists the views (s0, s1, …) and their setup.
"""


def load_cases(path: Path = CASES) -> List[dict]:
    return json.loads(path.read_text())["cases"]


def case_by_id(case_id: str) -> dict:
    for case in load_cases():
        if case["id"] == case_id:
            return case
    raise SystemExit(f"Unknown case: {case_id}")


def source_at(revision: str, artifact: str) -> str:
    result = subprocess.run(["git", "show", f"{revision}:docs/design/mockups/{artifact}.html"], cwd=ROOT,
                            capture_output=True, text=True, check=False)
    if result.returncode:
        raise SystemExit(f"Revision {revision} has no {artifact}.html: {result.stderr.strip()}")
    return result.stdout


def prepare(case: dict, out: Path, seed=None) -> Dict[str, str]:
    sys.path.insert(0, str(ROOT / "tools"))
    import mockup_shots  # noqa: PLC0415

    order = ["defect", "clean"]
    random.Random(seed).shuffle(order)
    key = {"case": case["id"], "a": order[0], "b": order[1]}
    for folder, kind in (("a", order[0]), ("b", order[1])):
        target = out / folder
        source = source_at(case[f"{kind}_revision"], case["artifact"])
        mockup_shots.render([case["artifact"]], [case["hash"]], case["views"], target, sources={case["artifact"]: source})
        (target / "page.html").write_text(source)
        (target / "prompt.md").write_text(PROMPT.format(**case))
    (out / "key.json").write_text(json.dumps(key, indent=2) + "\n")
    return key


def words(text: str, count: int = 0) -> str:
    """Lower-case words without punctuation; the first count words when count is set."""
    found = re.findall(r"[\w’']+", text.lower())
    return " ".join(found[:count] if count else found)


def finding_text(finding: dict) -> str:
    return words(" ".join(str(finding.get(k, "")) for k in ("problem", "region", "fix", "state")))


PROBE_WORDS = 6  # long enough that a different finding about the same block does not match


def score(case: dict, defect: List[dict], clean: List[dict]) -> dict:
    """Recall: expected problems found in the defect report. False positives: clean findings that cite them."""
    hits, missed = [], []
    for item in case["expected"]:
        probe = words(item["text"], PROBE_WORDS)
        found = any(probe in finding_text(f) for f in defect)
        (hits if found else missed).append(item["text"])
    probes = [words(item["text"], PROBE_WORDS) for item in case["expected"]]
    false_positives = [f.get("problem", "") for f in clean if any(p in finding_text(f) for p in probes)]
    recall = len(hits) / len(case["expected"]) if case["expected"] else 1.0
    return {"case": case["id"], "recall": round(recall, 3), "hits": hits, "missed": missed,
            "false_positives": false_positives}


def main(argv: List[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("list")
    prep = sub.add_parser("prepare")
    prep.add_argument("case")
    prep.add_argument("--out", type=Path)
    grade = sub.add_parser("score")
    grade.add_argument("folder", type=Path)
    grade.add_argument("--min-recall", type=float, default=0.75)
    args = parser.parse_args(argv)
    if args.command == "list":
        for case in load_cases():
            print(f"{case['id']}: {case['artifact']} {case['defect_revision']} -> {case['clean_revision']}, "
                  f"{len(case['expected'])} expected")
        return 0
    if args.command == "prepare":
        out = args.out or ROOT / ".local-output/design-review-eval" / args.case
        key = prepare(case_by_id(args.case), out)
        print(f"Prepared {key['case']} in {out}: review a/ and b/ separately; keep key.json from the reviewer.")
        return 0
    key = json.loads((args.folder / "key.json").read_text())
    reports = {kind: json.loads((args.folder / f"{folder}.json").read_text())
               for folder, kind in (("a", key["a"]), ("b", key["b"]))}
    result = score(case_by_id(key["case"]), reports["defect"], reports["clean"])
    print(json.dumps(result, indent=2, ensure_ascii=False))
    return 0 if result["recall"] >= args.min_recall and not result["false_positives"] else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
