#!/usr/bin/env python3
"""Embed the pinned offline engine and browser adapter; default checks freshness."""
import argparse
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
HTML = ROOT / 'docs/design/mockups/root-screens.html'
VENDOR = ROOT / 'docs/design/vendor/thinking-orbs'
START = '<!-- BEGIN THINKING ORBS -->'
END = '<!-- END THINKING ORBS -->'


def embedded():
    license_text = (VENDOR / 'LICENSE').read_text()
    engine = (VENDOR / 'engine.cjs').read_text()
    player = (ROOT / 'docs/design/mockups/thinking-orbs-player.js').read_text()
    return (f'{START}\n<script id="thinking-orbs-engine">\n/*\n'
            f'thinking-orbs 0.3.2 — Libraries.dev. See vendor provenance.\n{license_text}*/\n'
            'window.ThinkingOrbsEngine = (() => { const exports = {};\n'
            f'{engine}\nreturn exports; }})();\n</script>\n'
            f'<script id="thinking-orbs-player">\n{player}</script>\n{END}')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--write', action='store_true')
    args = parser.parse_args()
    source = HTML.read_text()
    block = embedded()
    if START in source:
        before, rest = source.split(START, 1)
        _, after = rest.split(END, 1)
        expected = before + block + after
    else:
        expected = source.replace('<script>', block + '\n<script>', 1)
    if args.write:
        HTML.write_text(expected)
    elif expected != source:
        raise SystemExit('Stale orb embed. Run python3 tools/embed-thinking-orbs.py --write')


if __name__ == '__main__':
    main()
