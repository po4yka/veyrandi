"""Public diagnostic routing tests; controlled SDK output is not native proof."""
import json
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]


class CurrentAttemptDiagnosticTests(unittest.TestCase):
    """The real collector CLI owns selection; the synthetic SDK only records its input."""

    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = pathlib.Path(self.temporary.name).resolve()
        (self.root / 'tools').mkdir()
        for name in ('ci-ios.py', 'ci_processes.py', 'export-test-diagnostics.py'):
            shutil.copyfile(ROOT / 'tools' / name, self.root / 'tools' / name)
        self.results = self.root / '.local-output'
        self.results.mkdir()
        self.identity = {'repository': 'po4yka/veyrandi', 'repository_id': '10', 'run_id': '20',
                         'attempt': '2', 'commit': 'a' * 40, 'host': 'b' * 64,
                         'sdk': {'xcode': '27B52', 'sdk': '27.2', 'runtime': '24B8117', 'arch': 'arm64'}}
        binary = self.root / 'bin'
        binary.mkdir()
        sdk = binary / 'xcrun'
        sdk.write_text(f'#!{sys.executable}\n' + r'''
import json, os, pathlib, sys
a = sys.argv[1:]
with open(os.environ['CALLS'], 'a') as stream:
    stream.write(json.dumps(a) + '\n')
bundle = pathlib.Path(a[a.index('--path') + 1])
if not (bundle / 'Info.plist').is_file():
    print('Current SDK result is unreadable: Info.plist does not exist', file=sys.stderr)
    sys.exit(64)
if a[1:4] == ['get', 'test-results', 'summary']:
    print(json.dumps({'testFailures': [{'testIdentifierURL': 'test://bundle/Original/testFailed'}]}))
else:
    destination = pathlib.Path(a[a.index('--output-path') + 1])
    destination.mkdir(parents=True, exist_ok=True)
    suffix = a[a.index('--filter') + 1][1:]
    (destination / ('original' + suffix)).write_bytes(b'original controlled attachment')
''')
        sdk.chmod(0o755)
        self.calls = self.root / 'calls.jsonl'
        self.environment = dict(os.environ, PATH=str(binary) + os.pathsep + os.environ['PATH'],
                                CALLS=str(self.calls), GITHUB_REPOSITORY='po4yka/veyrandi',
                                GITHUB_REPOSITORY_ID='10', GITHUB_RUN_ID='20', GITHUB_RUN_ATTEMPT='2',
                                GITHUB_SHA='a' * 40)

    def collect(self, job='source', phase='failures'):
        return subprocess.run([sys.executable, str(self.root / 'tools/ci-ios.py'), 'collect-diagnostics',
                               '--phase', phase], cwd=self.root,
                              env=dict(self.environment, VEYRANDI_DIAGNOSTIC_JOB=job),
                              capture_output=True, text=True, timeout=15)

    def register_native(self, *, readable=True, status=65):
        bundle = self.results / 'tests-ui-0-11111111-2222-4333-8444-555555555555.xcresult'
        bundle.mkdir()
        if readable:
            (bundle / 'Info.plist').write_bytes(b'controlled SDK input')
        child = self.results / 'ci-child-ui-0'
        child.mkdir()
        receipt = {'id': 'ui-0', 'identity': self.identity, 'checkout': str(self.root),
                   'result': str(bundle.relative_to(self.root)), 'exit_code': status}
        path = child / 'receipt.json'
        path.write_text(json.dumps(receipt))
        return bundle, path, receipt

    def test_source_job_does_not_read_an_older_corrupt_native_bundle(self):
        stale = self.results / 'tests-ui-0-ec6db252-9bcb-4726-aa77-4743e9dd3302.xcresult'
        stale.mkdir()
        result = self.collect()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertFalse(self.calls.exists(), 'A source job must not query any native result through the SDK.')

    def test_registered_interrupted_result_is_exported_without_stale_neighbors_or_old_compact_files(self):
        bundle, _, _ = self.register_native(status=143)
        (self.results / 'tests-ui-1-old.xcresult').mkdir()
        old = self.results / 'compact-test-diagnostics/19-1/ui-0'
        old.mkdir(parents=True)
        (old / 'old.png').write_bytes(b'old attachment')
        (old / 'export-status.json').write_text('old status')
        result = self.collect('ui-0')
        self.assertEqual(result.returncode, 0, result.stderr)
        calls = [json.loads(line) for line in self.calls.read_text().splitlines()]
        self.assertEqual(len(calls), 3)
        self.assertTrue(all(call[call.index('--path') + 1] == str(bundle) for call in calls))
        self.assertEqual(calls[0][:4], ['xcresulttool', 'get', 'test-results', 'summary'])
        for call, extension in zip(calls[1:], ('*.png', '*.txt'), strict=True):
            self.assertEqual(call[call.index('--test-id') + 1], 'test://bundle/Original/testFailed')
            self.assertEqual(call[call.index('--filter') + 1], extension)
            self.assertNotIn('--only-failures', call)
        current = self.results / 'compact-test-diagnostics/20-2/ui-0'
        self.assertFalse((current / 'old.png').exists())
        self.assertEqual(json.loads((current / 'export-status.json').read_text())['attachmentCounts'],
                         {'png': 1, 'txt': 1})
        self.assertTrue(all(path.read_bytes() == b'original controlled attachment'
                            for path in current.rglob('original.*')))
        self.assertEqual((old / 'export-status.json').read_text(), 'old status')

    def test_unreadable_current_result_fails_even_with_a_cached_passed_summary(self):
        bundle, _, _ = self.register_native(readable=False)
        bundle.with_name(bundle.stem + '-summary.json').write_text(json.dumps({'testFailures': []}))
        result = self.collect('ui-0')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('Info.plist does not exist', result.stderr)
        status = self.results / 'compact-test-diagnostics/20-2/ui-0/export-status.json'
        self.assertEqual(len(json.loads(status.read_text())['errors']), 1)
        self.assertEqual(len(self.calls.read_text().splitlines()), 1)

    def test_foreign_identity_wrong_job_checkout_and_unsafe_paths_fail_before_sdk_access(self):
        bundle, path, receipt = self.register_native()
        variants = []
        for field in ('repository_id', 'run_id', 'attempt', 'commit'):
            changed = dict(receipt, identity={**self.identity, field: 'c' * 40 if field == 'commit' else '99'})
            variants.append(changed)
        variants += [dict(receipt, id='ui-1'), dict(receipt, checkout=str(self.root / 'other')),
                     dict(receipt, result='../tests-ui-0-outside.xcresult'),
                     dict(receipt, result=str(bundle)), dict(receipt, result='.local-output/tests-ui-1-old.xcresult')]
        for changed in variants:
            with self.subTest(receipt=changed):
                path.write_text(json.dumps(changed))
                result = self.collect('ui-0')
                self.assertNotEqual(result.returncode, 0)
                self.assertFalse(self.calls.exists())

    def test_a_lane_that_stopped_before_its_result_bundle_has_no_diagnostics(self):
        _, path, receipt = self.register_native()
        stopped = {key: value for key, value in receipt.items() if key != 'result'}
        path.write_text(json.dumps(dict(stopped, error='simctl timed out', exit_code=1)))
        result = self.collect('ui-0')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertFalse(self.calls.exists())
        path.write_text(json.dumps(dict(receipt, result='')))
        self.assertNotEqual(self.collect('ui-0').returncode, 0)

    def test_missing_receipt_and_symlink_receipt_or_bundle_fail_before_sdk_access(self):
        result = self.collect('ui-0')
        self.assertNotEqual(result.returncode, 0)
        bundle, path, _ = self.register_native()
        saved = path.with_suffix('.saved')
        path.rename(saved)
        path.symlink_to(saved)
        result = self.collect('ui-0')
        self.assertNotEqual(result.returncode, 0)
        path.unlink(); saved.rename(path)
        real = bundle.with_suffix('.real')
        bundle.rename(real)
        bundle.symlink_to(real, target_is_directory=True)
        result = self.collect('ui-0')
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse(self.calls.exists())

    def test_compact_upload_uses_the_same_current_scope_and_declares_the_job(self):
        action = (ROOT / '.github/actions/retain-ios-results/action.yml').read_text()
        self.assertEqual(action.count('VEYRANDI_DIAGNOSTIC_JOB: ${{ inputs.suffix }}'), 2)
        scoped = '.local-output/compact-test-diagnostics/${{ github.run_id }}-${{ github.run_attempt }}/${{ inputs.suffix }}/'
        self.assertIn('path: ' + scoped + '\n', action)
        self.assertIn('path: ' + scoped + 'failed-attachments/\n', action)


class DiagnosticExportTests(unittest.TestCase):
    def run_export(self, failed=True, sdk_failure=False):
        with tempfile.TemporaryDirectory() as temporary:
            root = pathlib.Path(temporary).resolve()
            results = root / "results"
            results.mkdir()
            (results / "tests-ipad-run.xcresult").mkdir()
            (results / "tests-ipad-run-summary.json").write_text(json.dumps({"testFailures": [
                {"testIdentifierString": "Root/testTitle()", "testIdentifierURL": "test://bundle/Root/testTitle",
                 "failureText": "actual geometry assertion"}] if failed else []}))
            (results / "test-ios.log").write_text("x" * 300000)
            binary = root / "bin"
            binary.mkdir()
            sdk = binary / "xcrun"
            sdk.write_text(f"#!{sys.executable}\n" +
                           "import json, os, pathlib, sys\n"
                           "a=sys.argv[1:]\n"
                           "with open(os.environ['CALLS'],'a') as f:f.write(json.dumps(a)+'\\n')\n"
                           "if os.environ['SDK_FAILURE']=='1':print('controlled SDK failure',file=sys.stderr);sys.exit(2)\n"
                           "if a[1:4]==['get','test-results','summary']:\n"
                           " print(pathlib.Path(a[a.index('--path')+1]).with_name(pathlib.Path(a[a.index('--path')+1]).stem+'-summary.json').read_text());sys.exit(0)\n"
                           "p=pathlib.Path(a[a.index('--output-path')+1]);p.mkdir(parents=True,exist_ok=True)\n"
                           "ext=a[a.index('--filter')+1][1:]\n"
                           "(p/('native'+ext)).write_bytes(b'original controlled bytes')\n"
                           "(p/'manifest.json').write_text('[{\"isAssociatedWithFailure\":false}]')\n")
            sdk.chmod(0o755)
            calls = root / "calls"
            environment = dict(os.environ, PATH=str(binary) + os.pathsep + os.environ["PATH"],
                               CALLS=str(calls), SDK_FAILURE=str(int(sdk_failure)))
            output = root / "compact"
            command = [sys.executable, str(ROOT / "tools/export-test-diagnostics.py"),
                       "--results-dir", str(results), "--output-dir", str(output),
                       "--result-bundle", str(results / 'tests-ipad-run.xcresult')]
            prepare = subprocess.run(command, env=environment, capture_output=True, text=True)
            export = subprocess.run(command + ["--export-failures"], env=environment,
                                    capture_output=True, text=True)
            recorded = [json.loads(line) for line in calls.read_text().splitlines()] if calls.exists() else []
            files = {str(p.relative_to(output)): p.read_bytes() for p in output.rglob('*') if p.is_file()}
            return prepare, export, recorded, files

    def test_original_keepalways_png_txt_are_exported_by_exact_failed_identity(self):
        prepare, result, calls, files = self.run_export()
        self.assertEqual(prepare.returncode, 0, prepare.stderr)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len(calls), 3)
        self.assertEqual(calls[0][:4], ['xcresulttool', 'get', 'test-results', 'summary'])
        for call, glob in zip(calls[1:], ("*.png", "*.txt"), strict=True):
            self.assertEqual(call[:3], ["xcresulttool", "export", "attachments"])
            self.assertEqual(call[call.index('--test-id') + 1], "test://bundle/Root/testTitle")
            self.assertEqual(call[call.index('--filter') + 1], glob)
            self.assertNotIn('--only-failures', call)
        self.assertEqual(sum(p.endswith('native.png') for p in files), 1)
        self.assertEqual(sum(p.endswith('native.txt') for p in files), 1)
        self.assertEqual(len(files['logs/test-ios.log']), 262144)
        self.assertIn('tests-ipad-run-summary.json', files)
        self.assertEqual(json.loads(files['export-status.json'])['attachmentCounts'], {'png': 1, 'txt': 1})

    def test_passed_tests_do_not_export_attachments(self):
        _, result, calls, _ = self.run_export(failed=False)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(len(calls), 1)
        self.assertEqual(calls[0][:4], ['xcresulttool', 'get', 'test-results', 'summary'])

    def test_sdk_errors_retain_compact_files_and_explicit_collection_failure(self):
        prepare, result, calls, files = self.run_export(sdk_failure=True)
        self.assertEqual(prepare.returncode, 0, prepare.stderr)
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(len(calls), 1)
        self.assertIn('tests-ipad-run-summary.json', files)
        self.assertIn(b'failed', files['export-status.json'])
        self.assertIn(b'controlled SDK failure', files['export-status.json'])

    def test_full_sdk_upload_capacity_keeps_contents_and_normal_failure_semantics(self):
        workflow = (ROOT / '.github/workflows/ci.yml').read_text()
        block = workflow.split('- name: Retain test results and diagnostics\n', 1)[1].split('\n      - name:', 1)[0]
        self.assertIn('        timeout-minutes: 10\n', block)
        self.assertIn('        if: always()\n', block)
        self.assertNotIn('continue-on-error', block)
        self.assertIn('uses: ./.github/actions/retain-ios-results', block)
        self.assertIn('phase: full', block)
        block = (ROOT / '.github/actions/retain-ios-results/action.yml').read_text().split(
            '- name: Retain test results and diagnostics\n', 1)[1]
        self.assertIn('actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9', block)
        self.assertIn('        retention-days: 7\n', block)
        for path in ('.local-output/*.xcresult', '.local-output/*.log',
                     '.local-output/static-analysis.*/build.log', '.local-output/snapshot-diffs-*/'):
            self.assertIn(path, block)

    def test_compact_upload_precedes_collection_and_unchanged_full_upload(self):
        workflow = (ROOT / '.github/actions/retain-ios-results/action.yml').read_text()
        first = workflow.index('- name: Retain compact test diagnostics')
        export = workflow.index('- name: Export failed-test image and text diagnostics')
        full = workflow.index('- name: Retain test results and diagnostics')
        self.assertLess(first, export)
        self.assertLess(export, full)
        for name in ('Retain compact test diagnostics', 'Export failed-test image and text diagnostics',
                     'Retain failed-test image and text diagnostics'):
            block = workflow.split('- name: ' + name, 1)[1].split('\n    - name:', 1)[0]
            self.assertIn('always()', block)
            if name.startswith('Export'):
                self.assertIn("inputs.lane-failed == 'true'", block)


if __name__ == '__main__':
    unittest.main()
