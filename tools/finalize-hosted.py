#!/usr/bin/env python3
"""Verify artifacts from the latest execution of each required native group."""
import hashlib
import importlib.util
import io
import json
import os
from pathlib import Path
import re
import sys
import tempfile
from urllib.request import Request, urlopen
import zipfile


ROOT = Path(__file__).resolve().parents[1]
# The XCUITest lanes run only on the owner's Mac: on a 3-core hosted runner the UI batches and the
# iPad lane passed their 50 minute bound with most cases left, and e2e lost cases on waits
# (runs 46736591965 and 46805384320).
GROUPS = {'unit-snapshot': ('unit', 'snapshot')}
LANES = tuple(lane for lanes in GROUPS.values() for lane in lanes)
MAX_BYTES = 64 * 1024 * 1024


def coordinator():
    spec = importlib.util.spec_from_file_location('ci_ios', ROOT / 'tools/ci-ios.py')
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def read_api(repository, path):
    request = Request(f'https://api.github.com/repos/{repository}/actions/{path}')
    # Artifact downloads redirect to signed storage URLs. Keep the token on the API request.
    request.add_unredirected_header('Authorization', 'Bearer ' + os.environ['GH_TOKEN'])
    with urlopen(request, timeout=45) as response:
        data = response.read(MAX_BYTES + 1)
    if len(data) > MAX_BYTES:
        raise ValueError('Actions response exceeds the artifact size bound.')
    return data


def pages(repository, path, field):
    page = 1
    while True:
        separator = '&' if '?' in path else '?'
        entries = json.loads(read_api(repository, f'{path}{separator}per_page=100&page={page}'))[field]
        yield from entries
        if len(entries) < 100:
            return
        page += 1


def successful_attempt(jobs, group, sha, current_attempt):
    matches = [job for job in jobs if job['name'] == 'Native ' + group]
    if not matches:
        raise ValueError(f'No native producer for {group}.')
    latest = max(job['run_attempt'] for job in matches)
    latest_jobs = [job for job in matches if job['run_attempt'] == latest]
    if len(latest_jobs) != 1 or not 1 <= latest <= current_attempt:
        raise ValueError(f'Ambiguous native producer for {group}.')
    job = latest_jobs[0]
    if job['head_sha'] != sha or job['status'] != 'completed' or job['conclusion'] != 'success':
        raise ValueError(f'The latest producer for {group} did not succeed at this commit.')
    return latest


def verified_files(metadata, data, expected):
    if metadata['expired'] or metadata['digest'] != 'sha256:' + hashlib.sha256(data).hexdigest():
        raise ValueError('Expired artifact or artifact digest mismatch.')
    with zipfile.ZipFile(io.BytesIO(data)) as archive:
        members = archive.infolist()
        if sorted(item.filename for item in members) != sorted(expected):
            raise ValueError('Unexpected, missing or duplicate artifact members.')
        if sum(item.file_size for item in members) > MAX_BYTES:
            raise ValueError('Expanded artifact exceeds the size bound.')
        return {item.filename: archive.read(item) for item in members}


def run():
    ci = coordinator()
    identity = {key: os.environ[env] for key, env in (
        ('repository', 'GITHUB_REPOSITORY'), ('repository_id', 'GITHUB_REPOSITORY_ID'),
        ('run_id', 'GITHUB_RUN_ID'), ('commit', 'GITHUB_SHA'), ('attempt', 'GITHUB_RUN_ATTEMPT'))}
    repo = identity['repository']
    if repo != 'po4yka/veyrandi':
        raise ValueError('Unexpected repository.')
    run_id = int(identity['run_id'])
    attempt = int(identity['attempt'])
    endpoint = f'runs/{run_id}'
    jobs = list(pages(repo, endpoint + '/jobs?filter=all', 'jobs'))
    artifacts = list(pages(repo, endpoint + '/artifacts', 'artifacts'))

    def download(candidates, expected):
        if len(candidates) != 1:
            raise ValueError('Missing or ambiguous artifact for ' + ', '.join(expected))
        item = candidates[0]
        origin = item['workflow_run']
        if (origin['id'], origin['head_sha'], origin['repository_id']) != (
                run_id, identity['commit'], int(identity['repository_id'])):
            raise ValueError('Artifact is from a different run, repository or commit.')
        return verified_files(item, read_api(repo, f'artifacts/{item["id"]}/zip'), expected)

    discovery_id = int(os.environ['DISCOVERY_ARTIFACT_ID'])
    candidates = [a for a in artifacts if a['id'] == discovery_id and
                  re.fullmatch(rf'ci-discovery-{run_id}-[1-9][0-9]*', a['name'])]
    raw = download(candidates, ['discovery.json'])['discovery.json']
    plan = ci.coverage_plan(ci.decode_discovery(json.loads(raw)))
    discovery_digest = hashlib.sha256(raw).hexdigest()
    sdk = {'xcode': ci.XCODE_BUILD, 'sdk': ci.SDK_VERSION, 'runtime': ci.RUNTIME_BUILD, 'arch': 'arm64'}
    with tempfile.TemporaryDirectory() as directory:
        results = Path(directory)
        for group, lanes in GROUPS.items():
            producer_attempt = successful_attempt(jobs, group, identity['commit'], attempt)
            name = f'ci-group-{group}-{run_id}-{producer_attempt}'
            files = download([a for a in artifacts if a['name'] == name], [lane + '.json' for lane in lanes])
            for filename, data in files.items():
                child = json.loads(data)
                saved = child['identity']
                ci.validate_identity(saved)
                required = {**identity, 'attempt': str(producer_attempt), 'sdk': sdk}
                if any(saved[key] != value for key, value in required.items()) or child.get('discovery_sha256') != discovery_digest:
                    raise ValueError(f'Receipt identity or discovery mismatch in {filename}.')
                (results / filename).write_bytes(data)
        ci.verify_native_results(plan, results, LANES)



if __name__ == '__main__':
    try:
        with coordinator().admitted_phase("finalize"):
            run()
    except (KeyError, OSError, ValueError, zipfile.BadZipFile) as error:
        sys.exit(f'Hosted final verification failed: {error}')
