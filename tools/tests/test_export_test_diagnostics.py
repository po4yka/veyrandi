"""Public diagnostic routing tests; controlled SDK output is not native proof."""
import json
import os
import pathlib
import subprocess
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]


class DiagnosticExportTests(unittest.TestCase):
    def run_export(self, failed=True, sdk_failure=False):
        with tempfile.TemporaryDirectory() as temporary:
            root = pathlib.Path(temporary)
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
                       "--results-dir", str(results), "--output-dir", str(output)]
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
        self.assertEqual(len(calls), 2)
        for call, glob in zip(calls, ("*.png", "*.txt")):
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
        self.assertEqual(calls, [])

    def test_sdk_errors_retain_compact_files_and_explicit_collection_failure(self):
        prepare, result, calls, files = self.run_export(sdk_failure=True)
        self.assertEqual(prepare.returncode, 0, prepare.stderr)
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(len(calls), 2)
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
        self.assertIn('actions/upload-artifact@043fb46d1a93c77aae656e7c1c64a875d1fc6a0a', block)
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


if __name__ == '__main__':
    unittest.main()
