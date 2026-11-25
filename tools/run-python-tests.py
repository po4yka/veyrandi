#!/usr/bin/env python3
"""Run the Python tool tests in parallel worker processes.

Usage: tools/run-python-tests.py [DIRECTORY]   (default: tools/tests)
Each worker runs `python3 -m unittest` for a batch of test IDs, so the largest module or class does not set the duration.
A failed test, an import error, or a worker that reports a different test count fails the command.
"""
import concurrent.futures
import os
import pathlib
import re
import subprocess
import sys
import unittest

# Sixteen slow CI tests in one batch ran for 53 s and set the duration; four per batch gave 38 s on eight workers.
BATCH = 4
directory = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else pathlib.Path(__file__).parent / 'tests').resolve()
# Script entry does not add caller CWD, unlike the original python -m unittest command.
sys.path.insert(0, str(pathlib.Path.cwd()))
loader = unittest.TestLoader()
suite = loader.discover(str(directory), top_level_dir=str(directory))


def ids(tests):
    for test in tests:
        yield from ids(test) if isinstance(test, unittest.TestSuite) else [test.id()]


tests = [test for test in ids(suite) if not test.startswith('unittest.loader.')]
if not tests:
    for error in loader.errors:
        sys.stderr.write(error + '\n')
    sys.stderr.write('No Python tests were discovered.\n')
    sys.exit(1)
batches = [tests[index:index + BATCH] for index in range(0, len(tests), BATCH)]
# Workers keep the caller's working directory, as `unittest discover -s DIRECTORY` does.
environment = {**os.environ, 'PYTHONPATH': os.pathsep.join(filter(None, [str(directory), os.environ.get('PYTHONPATH')]))}


def run(batch):
    result = subprocess.run([sys.executable, '-m', 'unittest', '-q', *batch], env=environment, capture_output=True, text=True)
    ran = re.search(r'^Ran (\d+) tests?', result.stderr, re.M)
    if result.returncode == 0 and ran and int(ran.group(1)) == len(batch):
        return None
    return result.stderr + result.stdout + ('' if ran else f"\nThe worker stopped without a result for: {' '.join(batch)}\n")


# Eight was faster than four and all 14 CPUs on the measured host (speed-up-source-check evidence.md).
with concurrent.futures.ThreadPoolExecutor(max_workers=min(8, os.cpu_count() or 1)) as pool:
    failures = [output for output in pool.map(run, batches) if output]
for error in loader.errors:
    sys.stderr.write(error + '\n')
for output in failures:
    sys.stderr.write(output)
print(f'Ran {len(tests)} tests in {len(batches)} workers; {len(failures)} failed workers; {len(loader.errors)} import errors.')
sys.exit(1 if failures or loader.errors else 0)
