#!/usr/bin/env python3
"""Plan every selected semantic input using verified iOS or macOS compiler evidence."""
import argparse
import pathlib
import re

from analysis_compiler import invocations, option
from analysis_scope import host_only, inventory


DIRECTIVE = re.compile(r'^\s*#(?:if|elseif)\s+([^\n]+)', re.MULTILINE)
ATOM = re.compile(r'\s*(\&\&|\|\||!|\(|\)|[A-Za-z_][\w.]*(?:\([^()]*\))?)')


def host_condition(expression):
    """Evaluate OS predicates; other compiler predicates may be true or false."""
    expression = expression.split('//', 1)[0].strip()
    tokens = []
    while expression:
        found = ATOM.match(expression)
        if not found:
            raise ValueError('Unsupported macOS compiler condition: ' + expression)
        tokens.append(found.group(1)); expression = expression[found.end():]
    position = 0

    def term():
        nonlocal position
        if position >= len(tokens):
            raise ValueError('Incomplete macOS compiler condition.')
        token = tokens[position]; position += 1
        if token == '!':
            return {not value for value in term()}
        if token == '(':
            value = logical_or()
            if position >= len(tokens) or tokens[position] != ')':
                raise ValueError('Unbalanced macOS compiler condition.')
            position += 1
            return value
        os_name = re.fullmatch(r'os\(\s*(\w+)\s*\)', token)
        if os_name:
            return {os_name.group(1) == 'macOS'}
        if token in {'true', 'false'}:
            return {token == 'true'}
        if token in {'&&', '||', ')'}:
            raise ValueError('Invalid macOS compiler condition.')
        return {False, True}

    def logical_and():
        nonlocal position
        result = term()
        while position < len(tokens) and tokens[position] == '&&':
            position += 1
            right = term(); result = {a and b for a in result for b in right}
        return result

    def logical_or():
        nonlocal position
        result = logical_and()
        while position < len(tokens) and tokens[position] == '||':
            position += 1
            right = logical_and(); result = {a or b for a in result for b in right}
        return result

    result = logical_or()
    if position != len(tokens):
        raise ValueError('Unexpected macOS compiler condition token.')
    return True in result


def needs_host(source):
    return any(re.search(r'\bos\(\s*macOS\s*\)', match.group(1))
               and host_condition(match.group(1)) for match in DIRECTIVE.finditer(source))


def verified_inputs(log, root, platform):
    inputs = set()
    for arguments, sources in invocations(log, root):
        target = option(arguments, '-target')
        sdk = pathlib.Path(option(arguments, '-sdk')).name.lower()
        valid = (re.fullmatch(r'[\w]+-apple-macosx?\d+(?:\.\d+)*', target) is not None
                 and sdk.startswith('macosx') and sdk.endswith('.sdk')) \
            if platform == 'host' else \
            ('-apple-ios' in target and target.endswith('-simulator')
             and sdk.startswith('iphonesimulator') and sdk.endswith('.sdk'))
        if valid:
            inputs.update(sources)
    return inputs


def require_clean(log, expected, root):
    for line in log.splitlines():
        match = re.match(r'^(.*\.swift)(?::\d+){0,2}: (?:warning|error):', line)
        if match:
            path = pathlib.Path(match.group(1))
            path = (path if path.is_absolute() else root / path).resolve()
            if path in expected:
                raise ValueError('First-party compiler diagnostic: ' + line)


def plan(root, scope, ios_log, host_log):
    expected = inventory(root)
    selected = {pathlib.Path(line).resolve() for line in (scope / 'expected.txt').read_text().splitlines() if line}
    if selected - expected:
        raise ValueError('Analysis selection is outside the first-party inventory.')
    ios_text = ios_log.read_text(); host_text = host_log.read_text()
    require_clean(ios_text, expected, root); require_clean(host_text, expected, root)
    ios = verified_inputs(ios_text, root, 'ios')
    host = verified_inputs(host_text, root, 'host')
    host_targets = {path for path in expected if host_only(root, path)}
    if not expected or expected - host_targets - ios:
        missing = sorted(expected - host_targets - ios)
        raise ValueError('Missing iOS compiler context: ' + ', '.join(str(p) for p in missing))
    host_required = host_targets | {path for path in expected if needs_host(path.read_text())}
    if host_required - host:
        raise ValueError('Missing macOS compiler context: ' + ', '.join(str(p) for p in sorted(host_required - host)))
    groups = max(1, len(list(scope.glob('group-*.txt'))))
    partitions = {'host': selected & host_required, 'ios': selected - host_required}
    for platform, paths in partitions.items():
        destination = scope.parent / platform / 'scope'
        destination.mkdir(parents=True, exist_ok=False)
        ordered = sorted(paths)
        (destination / 'expected.txt').write_text(''.join(f'{path}\n' for path in ordered))
        for index in range(min(groups, len(paths))):
            (destination / f'group-{index}.txt').write_text(''.join(f'{p}\n' for p in ordered[index::groups]))
    print(f'Platform plan covers {len(selected)} files: {len(partitions["host"])} host, '
          f'{len(partitions["ios"])} iOS; full iOS compiler inventory {len(expected)}.')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('scope', type=pathlib.Path)
    parser.add_argument('ios_log', type=pathlib.Path)
    parser.add_argument('host_log', type=pathlib.Path)
    parser.add_argument('--root', type=pathlib.Path, default=pathlib.Path(__file__).resolve().parents[1])
    args = parser.parse_args()
    try:
        plan(args.root.resolve(), args.scope.resolve(), args.ios_log.resolve(), args.host_log.resolve())
    except (OSError, ValueError) as error:
        parser.exit(1, f'Invalid analysis platform evidence: {error}\n')


if __name__ == '__main__':
    main()
