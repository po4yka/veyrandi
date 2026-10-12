#!/usr/bin/env python3
"""Line map of a Veyrandi HTML mockup, so an agent can read bounded ranges of a large file.

The script lists:

1. Regions: each banner comment (`/* ===== title ===== */`, `/* ----- title ----- */`, or the
   same in `<!-- -->` or `//`) with its line range. A region ends before the next banner.
2. Registries: each top-level `PAGES['key']` and `ACTION_HANDLERS['name']` assignment, and each
   key of a top-level `Object.assign(ACTION_HANDLERS, { ... })` block.
3. Long lines: lines longer than 2,000 characters. They hold embedded fonts, symbol outlines,
   or images. Do not print them; read the lines around them.

Usage:
  mockup-map.py <mockup.html> [--functions] [--find NAME]

--functions adds each top-level function and arrow function with its line.
--find NAME prints only the lines that define or name NAME: a page, an action, a function,
a `data-action` value, or a quoted string. Long lines are elided.

Python 3 standard library only. Exit code 0: map printed; 1: --find matched no line;
2: bad input.
"""
import argparse
import pathlib
import re
import sys

LONG = 2000
EXCERPT = 140
BANNER = re.compile(r'^\s*(?:/\*|<!--|//)\s*(?:={5,}|-{5,})\s*(.*?)\s*(?:={3,}|-{3,})?\s*(?:\*/|-->)?\s*$')
PAGE = re.compile(r"^PAGES\['([^']+)'\]\s*=")
HANDLER = re.compile(r"^ACTION_HANDLERS\['([^']+)'\]\s*=")
HANDLER_BLOCK = re.compile(r'^Object\.assign\(ACTION_HANDLERS,\s*\{\s*$')
BLOCK_KEY = re.compile(r"""^  (?:'([^']+)'|"([^"]+)"|([A-Za-z_$][\w$]*))\s*:""")
FUNCTION = re.compile(r'^\s{0,2}(?:async\s+)?function\s+([A-Za-z_$][\w$]*)\s*\(')
ARROW = re.compile(r'^\s{0,2}const\s+([A-Za-z_$][\w$]*)\s*=\s*(?:async\s*)?(?:\([^)]*\)|[A-Za-z_$][\w$]*)\s*=>')


def banner_title(line):
    match = BANNER.match(line)
    if not match:
        return None
    title = match.group(1).strip().rstrip('=-').strip() or '(untitled)'
    return title if len(title) <= EXCERPT else title[:EXCERPT - 1] + '…'


def excerpt(line):
    text = line.strip()
    if len(line) > LONG:
        return f'<long line: {len(line):,} characters, elided>'
    return text if len(text) <= EXCERPT else text[:EXCERPT - 1] + '…'


def regions(lines):
    starts = [(number, title) for number, line in enumerate(lines, 1)
              if len(line) <= LONG and (title := banner_title(line))]
    out = []
    for index, (start, title) in enumerate(starts):
        end = starts[index + 1][0] - 1 if index + 1 < len(starts) else len(lines)
        out.append((start, end, title))
    return out


def handler_name(line, in_block):
    """The action name that a line registers, or None."""
    if in_block:
        match = BLOCK_KEY.match(line)
        return next((g for g in match.groups() if g), None) if match else None
    match = HANDLER.match(line)
    return match.group(1) if match else None


def block_lines(lines):
    """For each line, whether it is inside a top-level Object.assign(ACTION_HANDLERS, {...}) block."""
    inside, out = False, []
    for line in lines:
        if inside and line.startswith('});'):
            inside = False
        out.append(inside)
        if HANDLER_BLOCK.match(line):
            inside = True
    return out


def definitions(lines, functions):
    pages, handlers, named = [], [], []
    for (number, line), in_block in zip(enumerate(lines, 1), block_lines(lines)):
        if len(line) > LONG:
            continue
        if name := handler_name(line, in_block):
            handlers.append((number, name))
        elif match := PAGE.match(line):
            pages.append((number, match.group(1)))
        elif functions and (match := FUNCTION.match(line) or ARROW.match(line)):
            named.append((number, match.group(1)))
    return pages, handlers, named


def find(lines, name):
    quoted = re.compile(r"""(['"`])""" + re.escape(name) + r"""(?::[^'"`]*)?\1""")
    action = re.compile(r'data-action="' + re.escape(name) + r'(?::[^"]*)?"')
    word = re.compile(r'(?<![\w$])' + re.escape(name) + r'(?![\w$])')
    hits = []
    for (number, line), in_block in zip(enumerate(lines, 1), block_lines(lines)):
        if len(line) > LONG:
            if name in line:
                hits.append((number, 'long line', excerpt(line)))
            continue
        page = PAGE.match(line)
        if page and page.group(1) == name:
            kind = 'page'
        elif handler_name(line, in_block) == name:
            kind = 'action'
        elif (match := FUNCTION.match(line) or ARROW.match(line)) and match.group(1) == name:
            kind = 'function'
        elif action.search(line):
            kind = 'data-action'
        elif quoted.search(line):
            kind = 'string'
        elif word.search(line):
            kind = 'use'
        else:
            continue
        hits.append((number, kind, excerpt(line)))
    return hits


def main(argv=None):
    parser = argparse.ArgumentParser(description='Line map of a Veyrandi HTML mockup.')
    parser.add_argument('mockup', type=pathlib.Path)
    parser.add_argument('--functions', action='store_true', help='list top-level functions')
    parser.add_argument('--find', metavar='NAME', help='list the lines that define or name NAME')
    args = parser.parse_args(argv)
    try:
        lines = args.mockup.read_text(encoding='utf-8').splitlines()
    except (OSError, UnicodeDecodeError) as error:
        print(f'error: cannot read {args.mockup}: {error}', file=sys.stderr)
        return 2

    if args.find:
        hits = find(lines, args.find)
        for number, kind, text in hits:
            print(f'{number:>6}  {kind:<11} {text}')
        if not hits:
            print(f'no line names {args.find!r}', file=sys.stderr)
        return 0 if hits else 1

    print(f'{args.mockup}: {len(lines):,} lines')
    print('\n== Regions (start-end, title)')
    for start, end, title in regions(lines):
        print(f'{start:>6}-{end:<6} {title}')
    pages, handlers, named = definitions(lines, args.functions)
    print('\n== Pages (PAGES)')
    print('\n'.join(f'{n:>6}  {k}' for n, k in pages) or 'none')
    print('\n== Action handlers (ACTION_HANDLERS)')
    print('\n'.join(f'{n:>6}  {k}' for n, k in handlers) or 'none')
    if args.functions:
        print('\n== Functions')
        print('\n'.join(f'{n:>6}  {k}' for n, k in named) or 'none')
    long_lines = [(n, len(line)) for n, line in enumerate(lines, 1) if len(line) > LONG]
    print(f'\n== Long lines (over {LONG:,} characters; do not print)')
    print('\n'.join(f'{n:>6}  {size:,} characters' for n, size in long_lines) or 'none')
    return 0


if __name__ == '__main__':
    sys.exit(main())
