#!/usr/bin/env python3
"""Write and check the Veyrandi motion tokens.

The token source (docs/design/motion-tokens.json) stores every value. This tool only distributes it:
  --write --target FILE   replace the marked region of a page
  --check [--target ...]  report each drifted page and token (default: every registered page)
Exit codes: 0 success, 1 drift, 2 invalid input.

Page marker (only="..." lists the tokens, without the --mo- prefix, that this page declares):
  /* motion-tokens:begin css only="dur-fast dur-short" */ ... /* motion-tokens:end css */
"""
import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'docs/design/motion-tokens.json'
TARGETS = [ROOT / 'docs/design/index.html'] + [ROOT / f'docs/design/mockups/{n}.html' for n in (
    'root-screens', 'upcoming-calendar', 'motion-effects')]
TYPES = ('duration', 'cubicBezier', 'number')
REGION = re.compile(r'(?P<head>[ \t]*/\* motion-tokens:begin css (?P<args>[^*]*)\*/\n)(?P<body>.*?)(?P<tail>[ \t]*/\* motion-tokens:end css \*/)', re.S)
DECLARATION = re.compile(r'(--mo-[a-z-]+)\s*:\s*([^;]+);')


class InputError(Exception):
    pass


def load(path):
    try:
        data = json.loads(Path(path).read_text())
    except FileNotFoundError:
        raise InputError(f'{path}: token source not found')
    except json.JSONDecodeError as error:
        raise InputError(f'{path}: invalid JSON ({error})')
    tokens = data.get('motion')
    if not isinstance(tokens, dict) or not tokens:
        raise InputError(f'{path}: missing the "motion" group')
    for name, token in tokens.items():
        if token.get('$type') not in TYPES or '$value' not in token:
            raise InputError(f'{path}: token {name!r} needs a $type of {", ".join(TYPES)} and a $value')
    return tokens


def number(value):
    """A CSS number as the pages write it: no leading zero below 1."""
    text = f'{value:g}'
    return text[1:] if text.startswith('0.') else text


def css_value(token):
    css = token.get('$extensions', {}).get('dev.po4yka.css', {}).get('value')
    if css:
        return css
    value, kind = token['$value'], token['$type']
    if kind == 'duration':
        if value['unit'] not in ('s', 'ms'):
            raise InputError(f'duration unit {value["unit"]!r} is not s or ms')
        return number(value['value']) + value['unit']
    if kind == 'cubicBezier':
        return 'cubic-bezier(' + ','.join(number(v) for v in value) + ')'
    return number(value)


def declarations(tokens, names):
    unknown = [n for n in names if n not in tokens]
    if unknown:
        raise InputError(f'unknown motion tokens: {", ".join(unknown)}')
    return {f'--mo-{n}': css_value(tokens[n]) for n in names}


def region_names(match, path):
    found = re.search(r'only="([^"]*)"', match.group('args'))
    if not found or not found.group(1).split():
        raise InputError(f'{path}: motion-tokens:begin css needs only="..."')
    return found.group(1).split()


def render_page(tokens, text, path):
    match = REGION.search(text)
    if not match:
        raise InputError(f'{path}: no /* motion-tokens:begin css */ markers')
    decls = declarations(tokens, region_names(match, path))
    body = ''.join(f'  {k}:{v};\n' for k, v in decls.items())
    return text[:match.start('body')] + body + text[match.end('body'):]


def page_drift(tokens, path):
    text = Path(path).read_text()
    match = REGION.search(text)
    if not match:
        return [f'{path}: no /* motion-tokens:begin css */ markers']
    want = declarations(tokens, region_names(match, path))
    have = {k: v.strip() for k, v in DECLARATION.findall(match.group('body'))}
    problems = [f'{path}: {k} is {have.get(k, "missing")}, source says {v}' for k, v in want.items() if have.get(k) != v]
    problems += [f'{path}: {k} is not in the declared token list' for k in have if k not in want]
    return problems


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--source', default=SOURCE)
    parser.add_argument('--target', action='append', help='a page path; repeatable')
    parser.add_argument('--write', action='store_true')
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args(argv)
    if not (args.write or args.check):
        parser.error('choose --write or --check')
    try:
        tokens = load(args.source)
        problems = []
        if args.write:
            if not args.target:
                raise InputError('--write needs --target')
            for target in args.target:
                path = Path(target)
                if not path.exists():
                    raise InputError(f'{path}: target not found')
                path.write_text(render_page(tokens, path.read_text(), path))
        if args.check:
            for target in args.target or TARGETS:
                path = Path(target)
                if not path.exists():
                    raise InputError(f'{path}: target not found')
                problems += page_drift(tokens, path)
    except InputError as error:
        print(f'motion_tokens: {error}', file=sys.stderr)
        return 2
    for line in problems:
        print(line)
    return 1 if problems else 0


if __name__ == '__main__':
    sys.exit(main())
