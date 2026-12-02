"""Check artifact selection and receipt provenance when a native group runs again."""
import hashlib
import importlib.util
import io
import json
import os
from pathlib import Path
import unittest
from unittest.mock import patch
import zipfile

from tools.tests import test_ci_ios


ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('hosted', ROOT / 'tools/finalize-hosted.py')
hosted = importlib.util.module_from_spec(spec)
spec.loader.exec_module(hosted)


class HostedFinalTests(unittest.TestCase):
    def setUp(self):
        self.sha = 'a' * 40
        self.run_env = dict(GITHUB_REPOSITORY='po4yka/veyrandi', GITHUB_RUN_ID='70',
                            GITHUB_REPOSITORY_ID='7', GITHUB_SHA=self.sha,
                            GITHUB_RUN_ATTEMPT='2', DISCOVERY_ARTIFACT_ID='100')
        self.jobs = []
        self.artifacts = []
        self.data = {}

    def add_artifact(self, name, files):
        number = len(self.artifacts) + 100
        stream = io.BytesIO()
        with zipfile.ZipFile(stream, 'w') as archive:
            for path, content in files.items():
                archive.writestr(path, content)
        data = stream.getvalue()
        self.data[f'artifacts/{number}/zip'] = data
        self.artifacts.append(dict(id=number, name=name, expired=False,
                                   digest='sha256:' + hashlib.sha256(data).hexdigest(),
                                   workflow_run=dict(id=70, head_sha=self.sha, repository_id=7)))

    def add_job(self, group, attempt, result='success'):
        self.jobs.append(dict(name='Native ' + group, run_attempt=attempt, head_sha=self.sha,
                              status='completed', conclusion=result))

    def build_run(self):
        fixture = test_ci_ios.AggregateTests()
        fixture.setUp()
        self.addCleanup(fixture.doCleanups)
        results = fixture.make_results()
        enabled = [{'identifier': e['bundle'] + '/' + e['identifier']} for e in fixture.entries]
        discovery = json.dumps(dict(errors=[], values=[dict(testPlan='Veyrandi', disabledTests=[],
                                                           enabledTests=enabled)])).encode()
        self.add_artifact('ci-discovery-70-1', {'discovery.json': discovery})
        for group, lanes in hosted.GROUPS.items():
            current = 2 if group == 'unit-snapshot' else 1
            if current == 2:
                self.add_job(group, 1, 'failure')
            self.add_job(group, current)
            files = {}
            for lane in lanes:
                receipt = json.loads((results / (lane + '.json')).read_bytes())
                receipt.update(identity=dict(repository='po4yka/veyrandi', repository_id='7',
                                             run_id='70', attempt=str(current), commit=self.sha,
                                             host='b' * 64, sdk=dict(xcode='27B52', sdk='27.2',
                                                                    arch='arm64', runtime='24A434')),
                               discovery_sha256=hashlib.sha256(discovery).hexdigest(),
                               coverage={'App/View.swift': [9, 10]})
                files[lane + '.json'] = json.dumps(receipt)
            self.add_artifact(f'ci-group-{group}-70-{current}', files)

    def verify(self):
        def page(_repo, _endpoint, field):
            return self.jobs if field == 'jobs' else self.artifacts
        with patch.dict(os.environ, self.run_env), patch.object(hosted, 'pages', side_effect=page), \
                patch.object(hosted, 'read_api', side_effect=lambda _, path: self.data[path]):
            hosted.run()

    def test_mixed_attempts_reach_the_real_union_and_coverage_gate(self):
        self.build_run()
        # The repository requires a measured floor; supply this test run's independent threshold.
        from tempfile import TemporaryDirectory
        with TemporaryDirectory() as tmp:
            (Path(tmp) / 'tools').symlink_to(ROOT / 'tools', target_is_directory=True)
            (Path(tmp) / 'config').mkdir()
            for config in (ROOT / 'config').glob('*.json'):
                if config.name != 'native-coverage-floor.json':
                    (Path(tmp) / 'config' / config.name).symlink_to(config)
            (Path(tmp) / 'config/native-coverage-floor.json').write_text('{"areas":{"App":90}}')
            ci = hosted.coordinator()
            with patch.object(ci, 'ROOT', Path(tmp)), patch.object(hosted, 'coordinator', return_value=ci):
                self.verify()
                self.run_env['GITHUB_RUN_ATTEMPT'] = '3'
                self.add_job('unit-snapshot', 3, 'cancelled')
                with self.assertRaisesRegex(ValueError, 'did not succeed'):
                    self.verify()

    def test_digest_and_exact_members_are_checked_before_reading_receipts(self):
        self.add_artifact('group', {'ui-0.json': '{}', 'extra.json': '{}'})
        item = self.artifacts[0]
        with self.assertRaisesRegex(ValueError, 'members'):
            hosted.verified_files(item, self.data['artifacts/100/zip'], ['ui-0.json'])
        item['digest'] = 'sha256:' + '0' * 64
        with self.assertRaisesRegex(ValueError, 'digest'):
            hosted.verified_files(item, self.data['artifacts/100/zip'], ['ui-0.json'])

    def test_foreign_commit_and_duplicate_producers_fail(self):
        self.add_job('unit-snapshot', 1)
        with self.assertRaisesRegex(ValueError, 'did not succeed'):
            hosted.successful_attempt(self.jobs, 'unit-snapshot', 'f' * 40, 2)
        self.add_job('unit-snapshot', 1)
        with self.assertRaisesRegex(ValueError, 'Ambiguous'):
            hosted.successful_attempt(self.jobs, 'unit-snapshot', self.sha, 2)

    def test_hosted_groups_run_every_lane_except_the_xcuitest_lanes(self):
        self.assertEqual(hosted.LANES, ('unit', 'snapshot'))
        ci = hosted.coordinator()
        self.assertEqual(set(ci.NATIVE_LANES) - set(hosted.LANES), {f'ui-{index}' for index in range(8)} | {'e2e', 'ipad'})
