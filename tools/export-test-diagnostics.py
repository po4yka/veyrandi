#!/usr/bin/env python3
"""Prepare compact CI evidence and export original failed-test PNG/TXT attachments."""
import argparse
import hashlib
import json
import pathlib
import shutil
import subprocess
import sys
import time

LOG_LIMIT = 262144
COLLECTION_SECONDS = 150
COMMAND_SECONDS = 30


def prepare(results, output):
    output.mkdir(parents=True, exist_ok=True)
    for pattern in ('tests-*-summary.json', 'tests-*-tests.json', 'package-coverage.json'):
        for source in sorted(results.glob(pattern)):
            shutil.copyfile(source, output / source.name)
    logs = list(results.glob('*.log')) + list(results.glob('static-analysis.*/*.log'))
    for source in sorted(logs):
        destination = output / 'logs' / source.relative_to(results)
        destination.parent.mkdir(parents=True, exist_ok=True)
        with source.open('rb') as stream:
            stream.seek(max(0, source.stat().st_size - LOG_LIMIT))
            destination.write_bytes(stream.read(LOG_LIMIT))


def export_failures(results, output):
    deadline = time.monotonic() + COLLECTION_SECONDS
    errors = []
    exported = []

    def sdk(arguments):
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            raise TimeoutError('Diagnostic collection deadline expired.')
        try:
            return subprocess.run(['xcrun', 'xcresulttool', *arguments], check=True,
                                  capture_output=True, text=True,
                                  timeout=min(COMMAND_SECONDS, remaining)).stdout
        except subprocess.CalledProcessError as error:
            raise OSError(f'SDK exit {error.returncode}: {error.stderr[:2000]}') from error

    for bundle in sorted(results.glob('tests-*.xcresult')):
        summary_path = results / (bundle.stem + '-summary.json')
        try:
            if summary_path.exists():
                summary = json.loads(summary_path.read_text(encoding='utf-8'))
            else:
                summary = json.loads(sdk(['get', 'test-results', 'summary', '--path', str(bundle)]))
            if not isinstance(summary, dict):
                raise ValueError('SDK summary must be an object.')
            (output / (bundle.stem + '-summary.json')).write_text(json.dumps(summary, indent=2), encoding='utf-8')
            failures = summary.get('testFailures')
            if not isinstance(failures, list):
                raise ValueError('SDK summary testFailures must be an array.')
            identifiers = set()
            for failure in failures:
                if not isinstance(failure, dict):
                    raise ValueError('SDK failure must be an object.')
                identifier = failure.get('testIdentifierURL') or failure.get('testIdentifierString')
                if not isinstance(identifier, str) or not identifier:
                    raise ValueError('SDK failure lacks an exact test identity.')
                identifiers.add(identifier)
        except (OSError, ValueError, subprocess.SubprocessError, TimeoutError) as error:
            errors.append(f'{bundle.name}: summary failed: {error}')
            continue
        for identifier in sorted(identifiers):
            key = hashlib.sha256(identifier.encode()).hexdigest()[:16]
            for extension in ('png', 'txt'):
                destination = output / 'failed-attachments' / bundle.stem / key / extension
                destination.mkdir(parents=True, exist_ok=True)
                try:
                    sdk(['export', 'attachments', '--path', str(bundle), '--test-id', identifier,
                         '--output-path', str(destination), '--filter', '*.' + extension])
                    exported.append({'bundle': bundle.name, 'testIdentifier': identifier, 'filter': extension,
                                     'path': str(destination.relative_to(output)),
                                     'attachmentCount': sum(1 for file in destination.glob('*.' + extension)
                                                            if file.is_file())})
                except (OSError, subprocess.SubprocessError, TimeoutError) as error:
                    errors.append(f'{bundle.name}: {identifier} {extension} export failed: {error}')
    counts = {extension: sum(entry['attachmentCount'] for entry in exported if entry['filter'] == extension)
              for extension in ('png', 'txt')}
    status = {'exports': exported, 'attachmentCounts': counts, 'errors': errors}
    (output / 'export-status.json').write_text(json.dumps(status, indent=2), encoding='utf-8')
    for error in errors:
        print(error, file=sys.stderr)
    print(f"Failed-test diagnostics: {counts['png']} PNG, {counts['txt']} TXT retained; "
          f'{len(exported)} filtered exports; {len(errors)} collection errors.')
    return int(bool(errors))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--results-dir', type=pathlib.Path, default=pathlib.Path('.local-output'))
    parser.add_argument('--output-dir', type=pathlib.Path, default=pathlib.Path('.local-output/compact-test-diagnostics'))
    parser.add_argument('--export-failures', action='store_true')
    args = parser.parse_args()
    try:
        prepare(args.results_dir, args.output_dir)
        return export_failures(args.results_dir, args.output_dir) if args.export_failures else 0
    except OSError as error:
        print(f'Compact diagnostics preparation failed: {error}', file=sys.stderr)
        return 1


if __name__ == '__main__':
    sys.exit(main())
