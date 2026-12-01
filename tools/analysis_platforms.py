#!/usr/bin/env python3
"""Plan every selected semantic input using verified iOS or macOS compiler evidence."""
import argparse
import pathlib
import re

from analysis_compiler import invocations, option
from analysis_scope import host_only, inventory


MAXIMUM_SHARDS = 16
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


def shard(value):
    """Read 'INDEX/COUNT': one of COUNT equal parts of a platform, counted from 1."""
    found = re.fullmatch(r'([1-9]\d*)/([1-9]\d*)', value)
    if not found or not int(found[1]) <= int(found[2]) <= MAXIMUM_SHARDS:
        raise argparse.ArgumentTypeError(f'use INDEX/COUNT with 1 <= INDEX <= COUNT <= {MAXIMUM_SHARDS}')
    return int(found[1]), int(found[2])


def plan(root, scope, ios_log, host_log, platform_filter=None, part=(1, 1)):
    expected = inventory(root)
    selected = {pathlib.Path(line).resolve() for line in (scope / 'expected.txt').read_text().splitlines() if line}
    if not expected or selected - expected:
        raise ValueError('Analysis selection is outside the first-party inventory.')
    host_targets = {path for path in expected if host_only(root, path)}
    host_required = host_targets | {path for path in expected if needs_host(path.read_text())}
    groups = max(1, len(list(scope.glob('group-*.txt'))))
    partitions = {'host': selected & host_required, 'ios': selected - host_required}
    for platform, paths in partitions.items():
        if platform_filter and platform_filter != platform:
            continue
        host = platform == 'host'
        log = (host_log if host else ios_log).read_text()
        require_clean(log, expected, root)
        required = host_required if host else expected - host_targets
        missing = required - verified_inputs(log, root, platform)
        if missing:
            label = 'macOS' if host else 'iOS'
            raise ValueError(f'Missing {label} compiler context: ' + ', '.join(str(p) for p in sorted(missing)))
        destination = scope.parent / platform / 'scope'
        destination.mkdir(parents=True, exist_ok=False)
        # Every part checks the complete compiler evidence above; only the analyzer input is divided.
        ordered = sorted(paths)[part[0] - 1::part[1]]
        (destination / 'expected.txt').write_text(''.join(f'{path}\n' for path in ordered))
        for index in range(min(groups, len(ordered))):
            (destination / f'group-{index}.txt').write_text(''.join(f'{p}\n' for p in ordered[index::groups]))
    print(f'Platform plan covers {len(selected)} files: {len(partitions["host"])} host, '
          f'{len(partitions["ios"])} iOS; full iOS compiler inventory {len(expected)}; '
          f'analyzer part {part[0]} of {part[1]}.')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('scope', type=pathlib.Path)
    parser.add_argument('ios_log', type=pathlib.Path)
    parser.add_argument('host_log', type=pathlib.Path)
    parser.add_argument('--platform', choices=('ios', 'host'))
    parser.add_argument('--shard', type=shard, default=(1, 1), metavar='INDEX/COUNT',
                        help='Analyze one of COUNT equal parts of the selected platform.')
    parser.add_argument('--root', type=pathlib.Path, default=pathlib.Path(__file__).resolve().parents[1])
    args = parser.parse_args()
    if args.shard != (1, 1) and not args.platform:
        parser.error('--shard needs --platform')
    try:
        plan(args.root.resolve(), args.scope.resolve(), args.ios_log.resolve(), args.host_log.resolve(),
             args.platform, args.shard)
    except (OSError, ValueError) as error:
        parser.exit(1, f'Invalid analysis platform evidence: {error}\n')


if __name__ == '__main__':
    main()
