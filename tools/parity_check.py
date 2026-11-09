#!/usr/bin/env python3
"""Compare the accessibility tree of a mockup state with a native accessibility dump; report, never gate.

Usage:
  parity_check.py --native FILE [--state settings] [--lang en] [--deviations design.md] [--out DIR]
  parity_check.py --native FILE --web FILE

The browser side opens the mockup state in the pinned browser (tools/mockup_browser.py) and reads its
accessibility tree over the standard-library remote-debugging pipe. The native side is the JSON attachment
that UITests/ParityTreeExport.swift writes (export it with `xcrun xcresulttool export attachments`).
Both trees become ordered (type, label, value) rows; the report lists missing, extra, moved, and changed
rows. A label in backticks under a "Deviation" heading of --deviations is a recorded deviation. Output goes
to .local-output/parity/<time>/ with report.md and web.json. The exit status is 0 unless an input fails.
"""
import argparse
import datetime
import difflib
import fcntl
import json
import os
import re
import select
import signal
import subprocess
import sys
import tempfile
import time
import unicodedata
from pathlib import Path
from typing import Dict, List, Optional, Sequence, Set, Tuple

ROOT = Path(__file__).resolve().parents[1]
MOCKUPS = ROOT / "docs/design/mockups"
WINDOW = "600,1000"
# A state: the mockup, its address fragment, the element that shows the render is done, setup JavaScript, and
# the app-layer subtree to read.
STATES = {
    "settings": {"artifact": "root-screens", "hash": "frame=1&size=L&mode=light",
                 "ready": "[data-action=\"st-open\"]",
                 "setup": "document.querySelector('[data-action=\"st-open\"]').click()",
                 "scope": "[role=\"dialog\"]"},
}
WEB_ROLES = {"button": "button", "link": "button", "tab": "button", "radio": "button", "menuitem": "button",
             "switch": "switch", "checkbox": "switch", "textbox": "textField", "searchbox": "textField",
             "heading": "text", "StaticText": "text", "image": "image", "img": "image"}
NATIVE_TYPES = {"button": "button", "link": "button", "staticText": "text", "switch": "switch",
                "textField": "textField", "secureTextField": "textField", "searchField": "textField",
                "image": "image"}
# Resolves true when the selector matches within 10 s; the mockup renders after its load event.
APPEARS = ("new Promise(r => { const end = Date.now() + 10000; (function poll() {"
           " if (document.querySelector(%s)) r(true); else if (Date.now() > end) r(false);"
           " else setTimeout(poll, 100); })(); })")
SPACES = re.compile(r"\s+")

Row = Tuple[str, str, str]


def normalize(text: str) -> str:
    """Make equal text compare equal: NFC, U+2212 as a hyphen-minus, every space kind (\\s also matches
    no-break and thin spaces) as one space."""
    return SPACES.sub(" ", unicodedata.normalize("NFC", text or "").replace("\N{MINUS SIGN}", "-")).strip()


def web_rows(nodes: Sequence[dict], root_backend: Optional[int] = None) -> List[Row]:
    """Rows of a CDP Accessibility.getFullAXTree result, in tree order, under the node of root_backend.

    A named element is one row, as VoiceOver reads a native control or heading; its children add no rows."""
    by_id = {node["nodeId"]: node for node in nodes}
    roots = [n for n in nodes if root_backend is not None and n.get("backendDOMNodeId") == root_backend]
    if not roots:
        roots = [n for n in nodes if not n.get("parentId")]
    rows: List[Row] = []

    def visit(node: dict) -> None:
        kind = WEB_ROLES.get((node.get("role") or {}).get("value", ""))
        label = normalize(str((node.get("name") or {}).get("value", "")))
        value = normalize(str((node.get("value") or {}).get("value", "")))
        checked = {p.get("name"): p.get("value", {}).get("value") for p in node.get("properties", [])}.get("checked")
        if kind == "switch" and checked is not None:
            value = "1" if str(checked) == "true" else "0"
        if not node.get("ignored") and kind and (label or value):
            rows.append((kind, label, value))
            return
        for child in node.get("childIds", []):
            if child in by_id:
                visit(by_id[child])

    for root in roots:
        visit(root)
    return rows


def native_rows(tree: dict) -> List[Row]:
    """Rows of the UITests/ParityTreeExport.swift dump, in snapshot order."""
    rows: List[Row] = []

    def visit(node: dict) -> None:
        kind = NATIVE_TYPES.get(node.get("type", ""))
        label, value = normalize(node.get("label", "")), normalize(str(node.get("value", "")))
        if kind and (label or value):
            rows.append((kind, label, value))
            return
        for child in node.get("children", []):
            visit(child)

    visit(tree.get("root", tree))
    return rows


def diff(web: List[Row], native: List[Row]) -> Dict[str, list]:
    """Align rows by (type, label); report the rest as missing, extra, moved, or with a changed value."""
    keys_web, keys_native = [r[:2] for r in web], [r[:2] for r in native]
    found = {"missing": [], "extra": [], "moved": [], "changed": []}
    matcher = difflib.SequenceMatcher(a=keys_web, b=keys_native, autojunk=False)
    for tag, a0, a1, b0, b1 in matcher.get_opcodes():
        if tag == "equal":
            found["changed"] += [(web[a0 + i], native[b0 + i][2]) for i in range(a1 - a0)
                                 if web[a0 + i][2] != native[b0 + i][2]]
        else:
            found["missing"] += web[a0:a1]
            found["extra"] += native[b0:b1]
    for row in list(found["missing"]):
        twin = next((other for other in found["extra"] if other[:2] == row[:2]), None)
        if twin:
            found["missing"].remove(row)
            found["extra"].remove(twin)
            found["moved"].append(row)
            if twin[2] != row[2]:
                found["changed"].append((row, twin[2]))
    return found


def deviations(path: Optional[Path]) -> Set[str]:
    """Backticked labels under a heading that contains "Deviation" in an OpenSpec design.md."""
    if not path:
        return set()
    labels, inside = set(), False
    for line in path.read_text().splitlines():
        if line.startswith("#"):
            inside = "deviation" in line.lower()
        elif inside:
            labels.update(normalize(label) for label in re.findall(r"`([^`]+)`", line))
    return labels


def report(state: str, found: Dict[str, list], recorded: Set[str], counts: Tuple[int, int]) -> str:
    def show(row: Row) -> str:
        return f"{row[0]} \"{row[1]}\"" + (f" = \"{row[2]}\"" if row[2] else "")

    lines = [f"# Parity report: {state}", "",
             f"Mockup rows: {counts[0]}. Native rows: {counts[1]}. This report is evidence, not a gate.", ""]
    titles = {"missing": "In the mockup only", "extra": "In the native app only",
              "moved": "In a different order", "changed": "Different value"}
    skipped: Set[str] = set()
    for key, title in titles.items():
        entries = [(r[0], f"- {show(r[0])}; native \"{r[1]}\"") if key == "changed" else (r, f"- {show(r)}")
                   for r in found[key]]
        skipped.update(row[1] for row, _ in entries if row[1] in recorded)
        kept = [line for row, line in entries if row[1] not in recorded]
        lines += [f"## {title} ({len(kept)})", ""] + (kept or ["- none"]) + [""]
    skipped = sorted(skipped)
    lines += ["## Recorded deviations", ""] + ([f"- `{label}`" for label in skipped] or ["- none"])
    return "\n".join(lines) + "\n"


class Pipe:
    """Chrome DevTools Protocol over --remote-debugging-pipe: NUL-terminated JSON on file descriptors 3 and 4."""

    def __init__(self, command: List[str], timeout: float):
        commands_read, self.commands = os.pipe()
        self.results, results_write = os.pipe()
        # Copy the child ends to free descriptors above 4, so that dup2 to 3 and 4 cannot overwrite one of them.
        high = [fcntl.fcntl(fd, fcntl.F_DUPFD, 5) for fd in (commands_read, results_write)]
        os.close(commands_read)
        os.close(results_write)

        def child() -> None:
            os.dup2(high[0], 3)
            os.dup2(high[1], 4)

        self.process = subprocess.Popen(command, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                                        pass_fds=(3, 4), preexec_fn=child, start_new_session=True)
        for fd in high:
            os.close(fd)
        self.deadline, self.next_id, self.buffer = time.monotonic() + timeout, 0, b""

    def call(self, method: str, session: Optional[str] = None, **params) -> dict:
        self.next_id += 1
        message = {"id": self.next_id, "method": method, "params": params}
        if session:
            message["sessionId"] = session
        os.write(self.commands, json.dumps(message).encode() + b"\0")
        while True:
            while b"\0" not in self.buffer:
                wait = self.deadline - time.monotonic()
                if wait <= 0 or not select.select([self.results], [], [], wait)[0]:
                    raise TimeoutError(f"The browser did not answer {method}.")
                block = os.read(self.results, 1 << 20)
                if not block:
                    raise ConnectionError("The browser closed the pipe.")
                self.buffer += block
            raw, self.buffer = self.buffer.split(b"\0", 1)
            answer = json.loads(raw)
            if answer.get("id") == self.next_id:
                if "error" in answer:
                    raise RuntimeError(f"{method}: {answer['error']}")
                return answer.get("result", {})

    def evaluate(self, session: str, expression: str) -> dict:
        """Evaluate a promise; retry while the first navigation replaces the page context."""
        for attempt in range(20):
            try:
                return self.call("Runtime.evaluate", session, expression=expression, awaitPromise=True,
                                 returnByValue=True)
            except RuntimeError as error:
                if "context" not in str(error) or attempt == 19:
                    raise
                time.sleep(0.25)
        return {}

    def close(self) -> None:
        try:
            os.killpg(self.process.pid, signal.SIGKILL)
        except (ProcessLookupError, PermissionError):
            # The group already exited; macOS can report that as EPERM instead of ESRCH.
            pass
        self.process.wait()
        os.close(self.commands)
        os.close(self.results)


def browser_tree(state: dict, lang: str, timeout: float = 90) -> dict:
    """Open the state in the pinned browser; return the full accessibility tree and the backend id of the scope."""
    sys.path.insert(0, str(ROOT))
    sys.path.insert(0, str(ROOT / "tools/tests"))
    from chrome_capacity import render_lease  # noqa: PLC0415 - shared launch slots with the browser tests.
    from tools.mockup_browser import verify_runtime  # noqa: PLC0415

    page = MOCKUPS / f"{state['artifact']}.html"
    address = f"file://{page}#{state['hash']}&lang={lang}"
    with tempfile.TemporaryDirectory() as profile:
        command = [str(verify_runtime()), f"--user-data-dir={profile}", "--no-first-run",
                   "--no-default-browser-check", "--headless=new", "--disable-gpu", "--hide-scrollbars",
                   f"--window-size={WINDOW}", "--remote-debugging-pipe", address]
        with render_lease(command, deadline=time.monotonic() + timeout, timeout=timeout):
            pipe = Pipe(command, timeout)
            try:
                target = next((t for t in pipe.call("Target.getTargets")["targetInfos"] if t["type"] == "page"), None)
                if not target:
                    raise ValueError("The browser opened no page.")
                session = pipe.call("Target.attachToTarget", targetId=target["targetId"], flatten=True)["sessionId"]
                for selector, setup in ((state["ready"], state.get("setup")), (state["scope"], None)):
                    found = pipe.evaluate(session, APPEARS % json.dumps(selector))
                    if not found.get("result", {}).get("value"):
                        raise ValueError(f"No element matches {selector} in the state.")
                    if setup:
                        pipe.call("Runtime.evaluate", session, expression=setup)
                document = pipe.call("DOM.getDocument", session, depth=0)["root"]["nodeId"]
                scope = pipe.call("DOM.querySelector", session, nodeId=document, selector=state["scope"])["nodeId"]
                backend = pipe.call("DOM.describeNode", session, nodeId=scope)["node"]["backendNodeId"]
                pipe.call("Accessibility.enable", session)
                nodes = pipe.call("Accessibility.getFullAXTree", session)["nodes"]
            finally:
                pipe.close()
    return {"scope": backend, "nodes": nodes}


def main(argv: List[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--native", type=Path, required=True, help="JSON from UITests/ParityTreeExport.swift")
    parser.add_argument("--state", choices=sorted(STATES), default="settings")
    parser.add_argument("--lang", choices=("en", "ru"), default="en", help="must match the native launch")
    parser.add_argument("--web", type=Path, help="an earlier web.json instead of a browser run")
    parser.add_argument("--deviations", type=Path, help="the OpenSpec change design.md with the deviation list")
    parser.add_argument("--out", type=Path, help="output folder")
    args = parser.parse_args(argv)
    try:
        native = native_rows(json.loads(args.native.read_text()))
        raw = json.loads(args.web.read_text()) if args.web else browser_tree(STATES[args.state], args.lang)
        recorded = deviations(args.deviations)
    except (OSError, ValueError, KeyError, RuntimeError, subprocess.SubprocessError) as error:
        print(f"Parity check did not run: {error}", file=sys.stderr)
        return 2
    web = web_rows(raw["nodes"], raw.get("scope"))
    stamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    out = args.out or ROOT / ".local-output/parity" / stamp
    out.mkdir(parents=True, exist_ok=True)
    (out / "web.json").write_text(json.dumps(raw, ensure_ascii=False))
    (out / "report.md").write_text(report(args.state, diff(web, native), recorded, (len(web), len(native))))
    print(f"Parity report: {out / 'report.md'}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
