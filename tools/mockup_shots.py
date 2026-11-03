#!/usr/bin/env python3
"""Render mockup states as a screenshot matrix for review and handoff evidence.

Usage:
  mockup_shots.py --changed [--hash FRAGMENT ...] [--setup JS] [--out DIR]
  mockup_shots.py --artifact root-screens [--artifact NAME ...] [--hash 'screen=planning'] [--setup JS]
  mockup_shots.py --artifact NAME --dry-run

Each state renders at text size L and xxL, in light and dark appearance, in English and Russian, with the
review layer hidden (frame=1). --setup runs after load, for example "handleAction('sub-costs', {})", to reach
a pushed page that has no address key; repeat it for more views, such as a scroll to a lower section. The pinned browser comes from tools/mockup_browser.py; install it with
`python3 tools/mockup_browser.py install`. Output goes to .local-output/mockup-shots/<time>/ with an index.md.
"""
import argparse
import datetime
import itertools
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Dict, Iterable, List, Optional, Tuple

ROOT = Path(__file__).resolve().parents[1]
MOCKUPS = ROOT / "docs/design/mockups"
SIZES = ("L", "xxL")
MODES = ("light", "dark")
LANGS = ("en", "ru")
WINDOW = "600,1000"


def matrix(fragment: str = "") -> List[Tuple[str, str]]:
    """Return (label, address fragment) for each size, appearance, and language of one state."""
    extra = fragment.lstrip("#")
    cases = []
    for size, mode, lang in itertools.product(SIZES, MODES, LANGS):
        parts = [extra] if extra else []
        parts += ["frame=1", f"size={size}", f"mode={mode}", f"lang={lang}"]
        cases.append((f"{size}-{mode}-{lang}", "&".join(parts)))
    return cases


def changed_artifacts(root: Path = ROOT) -> List[str]:
    """Return the mockups that differ from HEAD or are new."""
    names = set()
    for command in (["git", "diff", "HEAD", "--name-only", "--", "docs/design/mockups"],
                    ["git", "ls-files", "--others", "--exclude-standard", "--", "docs/design/mockups"]):
        output = subprocess.run(command, cwd=root, capture_output=True, text=True, check=False).stdout
        names.update(Path(line).stem for line in output.splitlines() if line.endswith(".html"))
    return sorted(names)


def page_with_setup(source: str, setup: str) -> str:
    if not setup:
        return source
    script = "<script>window.addEventListener('load',()=>{try{" + setup + "}catch(e){console.error(e)}});</script></body>"
    return source.replace("</body>", script, 1)


def render(artifacts: Iterable[str], fragments: List[str], setups: List[str], out: Path,
           sources: Optional[Dict[str, str]] = None) -> List[Tuple[str, str, Path]]:
    """Render each artifact state: every fragment under every setup. sources maps an artifact to page text,
    for example from an earlier revision."""
    sys.path.insert(0, str(ROOT))
    sys.path.insert(0, str(ROOT / "tools/tests"))
    from chrome_process import run_chrome  # noqa: PLC0415 - shared launch lease with the browser tests.
    from tools.mockup_browser import verify_runtime  # noqa: PLC0415

    chrome = verify_runtime()
    out.mkdir(parents=True, exist_ok=True)
    shots = []
    with tempfile.TemporaryDirectory() as folder:
        for artifact in artifacts:
            source = (sources or {}).get(artifact) or (MOCKUPS / f"{artifact}.html").read_text()
            states = [(setup, fragment) for setup in (setups or [""]) for fragment in (fragments or [""])]
            for state, (setup, fragment) in enumerate(states):
                page = Path(folder) / f"{artifact}-{state}.html"
                page.write_text(page_with_setup(source, setup))
                for label, address in matrix(fragment):
                    target = out / f"{artifact}-s{state}-{label}.png"
                    run_chrome([str(chrome), "--headless=new", "--disable-gpu", "--hide-scrollbars",
                                f"--window-size={WINDOW}", "--virtual-time-budget=4000",
                                f"--screenshot={target}", f"file://{page}#{address}"],
                               profile=Path(folder) / "profile", timeout=90)
                    shutil.rmtree(Path(folder) / "profile", ignore_errors=True)
                    shots.append((artifact, address, target))
    index = ["# Mockup shots", ""]
    index += [f"- s{n}: setup `{setup or 'none'}`" for n, setup in enumerate(setups or [""])]
    index += [""] + [f"- `{artifact}#{address}`: [{target.name}]({target.name})" for artifact, address, target in shots]
    (out / "index.md").write_text("\n".join(index) + "\n")
    return shots


def main(argv: List[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--artifact", action="append", default=[], help="mockup base name, such as root-screens")
    parser.add_argument("--changed", action="store_true", help="render each mockup that differs from HEAD")
    parser.add_argument("--hash", action="append", default=[], help="state address fragment, such as screen=planning")
    parser.add_argument("--setup", action="append", default=[], help="JavaScript to run after load; repeat for more views")
    parser.add_argument("--out", type=Path, help="output folder")
    parser.add_argument("--dry-run", action="store_true", help="print the artifacts and addresses only")
    args = parser.parse_args(argv)
    artifacts = sorted(set(args.artifact) | (set(changed_artifacts()) if args.changed else set()))
    missing = [a for a in artifacts if not (MOCKUPS / f"{a}.html").is_file()]
    if missing or not artifacts:
        print(f"No mockup to render: {', '.join(missing) or 'give --artifact or --changed'}.", file=sys.stderr)
        return 2
    if args.dry_run:
        for artifact in artifacts:
            for fragment in args.hash or [""]:
                for label, address in matrix(fragment):
                    print(f"{artifact} {label} #{address}")
        return 0
    stamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    out = args.out or ROOT / ".local-output/mockup-shots" / stamp
    shots = render(artifacts, args.hash, args.setup, out)
    print(f"{len(shots)} screenshots in {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
