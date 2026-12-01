"""Execute the actual CI boot helper without a real device or native acceptance credit."""
import importlib.util
import json
import os
import pathlib
import subprocess
import sys
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]


def step(name):
    workflow = (ROOT / ".github/workflows/ci.yml").read_text(encoding="utf-8")
    return workflow.split(f"      - name: {name}\n", 1)[1].split("\n      - name:", 1)[0] + "\n"


class PhonePreflightTests(unittest.TestCase):
    def run_boot(self, getter=None, lane='ui-0'):
        with tempfile.TemporaryDirectory() as temporary:
            root = pathlib.Path(temporary)
            binary = root / "bin"
            binary.mkdir()
            fake = binary / "xcrun"
            fake.write_text(
                f"#!{sys.executable}\n"
                "import json, os, pathlib, sys\n"
                "args=sys.argv[1:]\n"
                "with open(os.environ['PREFLIGHT_CALLS'],'a') as f: f.write(json.dumps(args)+'\\n')\n"
                "if args[:2]==['simctl','ui']:\n"
                "    state=pathlib.Path(os.environ['PREFLIGHT_STATE'])\n"
                "    if len(args)==5: state.write_text(args[4])\n"
                "    else: print(os.environ.get('PREFLIGHT_GETTER',state.read_text()))\n"
                "if args[:2]==['simctl','io']:\n"
                "    pathlib.Path(args[4]).write_bytes(b'controlled screenshot command output')\n",
                encoding="utf-8",
            )
            fake.chmod(0o755)
            calls = root / "calls.jsonl"
            environment = dict(os.environ, PATH=str(binary) + os.pathsep + os.environ["PATH"],
                               VEYRANDI_SIMULATOR_ID="exact-owned-phone", PREFLIGHT_CALLS=str(calls),
                               PREFLIGHT_STATE=str(root / "appearance"))
            if getter is not None:
                environment["PREFLIGHT_GETTER"] = getter
            script = (
                "import importlib.util, pathlib\n"
                f"spec=importlib.util.spec_from_file_location('ci_ios', {str(ROOT / 'tools/ci-ios.py')!r})\n"
                "module=importlib.util.module_from_spec(spec); spec.loader.exec_module(module)\n"
                # Transport-only fixture: the separate lifecycle tests hold the actual owned lease.
                "phone=module.OwnedSimulator.__new__(module.OwnedSimulator)\n"
                f"phone.device='exact-owned-phone'; phone.lane={lane!r}; phone.output=pathlib.Path('.local-output')\n"
                "phone.output.mkdir(); phone.boot()\n"
            )
            result = subprocess.run([sys.executable, "-c", script], cwd=root,
                                    env=environment, capture_output=True, text=True, check=False)
            recorded = [json.loads(line) for line in calls.read_text().splitlines()]
            artifacts = sorted(str(path.relative_to(root)) for path in (root / ".local-output").glob("*"))
            log = root / ".local-output/preflight-phone-appearance.log"
            return result, recorded, artifacts, log.read_text() if log.exists() else ""

    def test_owned_boot_performs_one_dark_light_cycle_and_retains_actual_commands(self):
        result, calls, artifacts, log = self.run_boot()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(calls, [
            ["simctl", "boot", "exact-owned-phone"], ["simctl", "bootstatus", "exact-owned-phone", "-b"],
            ["simctl", "launch", "exact-owned-phone", "com.apple.Preferences"],
            ["simctl", "ui", "exact-owned-phone", "appearance", "dark"],
            ["simctl", "ui", "exact-owned-phone", "appearance"],
            ["simctl", "io", "exact-owned-phone", "screenshot", ".local-output/preflight-phone-appearance-dark.png"],
            ["simctl", "ui", "exact-owned-phone", "appearance", "light"],
            ["simctl", "ui", "exact-owned-phone", "appearance"],
            ["simctl", "io", "exact-owned-phone", "screenshot", ".local-output/preflight-phone-appearance-light.png"],
            ["simctl", "terminate", "exact-owned-phone", "com.apple.Preferences"],
        ])
        self.assertEqual(artifacts, [".local-output/preflight-phone-appearance-dark.png",
                                    ".local-output/preflight-phone-appearance-light.png",
                                    ".local-output/preflight-phone-appearance.log"])
        self.assertIn("dark: dark", log)
        self.assertIn("light: light", log)

    def test_the_first_launch_after_boot_has_a_longer_limit_than_other_commands(self):
        spec = importlib.util.spec_from_file_location('ci_ios_limits', ROOT / 'tools/ci-ios.py')
        module = importlib.util.module_from_spec(spec); spec.loader.exec_module(module)
        phone = module.OwnedSimulator.__new__(module.OwnedSimulator)
        phone.device = 'exact-owned-phone'; phone.lane = 'ui-0'
        calls = []
        appearance = ['light']

        def command(*arguments, timeout=module.OwnedSimulator.COMMAND_SECONDS):
            calls.append((arguments, timeout))
            if arguments[:3] == ('ui', 'exact-owned-phone', 'appearance'):
                if len(arguments) == 4:
                    appearance[0] = arguments[3]
                return appearance[0]
            return ''

        phone.command = command
        with tempfile.TemporaryDirectory() as temporary:
            phone.output = pathlib.Path(temporary)
            phone.boot()
        limits = {arguments[0]: timeout for arguments, timeout in calls if arguments[0] in ('launch', 'ui', 'terminate')}
        self.assertEqual(limits, {'launch': 300, 'ui': 120, 'terminate': 120})
        changes = [timeout for arguments, timeout in calls if arguments[0] == 'ui' and len(arguments) == 4]
        self.assertEqual(changes, [600, 600])

    def test_the_ipad_launches_settings_once_before_its_dark_appearance(self):
        result, calls, artifacts, _ = self.run_boot(lane='ipad')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(calls, [
            ["simctl", "boot", "exact-owned-phone"], ["simctl", "bootstatus", "exact-owned-phone", "-b"],
            ["simctl", "launch", "exact-owned-phone", "com.apple.Preferences"],
            ["simctl", "ui", "exact-owned-phone", "appearance", "dark"],
            ["simctl", "terminate", "exact-owned-phone", "com.apple.Preferences"],
        ])
        self.assertEqual(artifacts, [])

    def test_bad_getter_fails_and_terminates_only_owned_settings(self):
        result, calls, _, _ = self.run_boot(getter="unknown")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(calls[-1], ["simctl", "terminate", "exact-owned-phone", "com.apple.Preferences"])

    def test_full_phone_capacity_and_preflight_artifact_are_retained(self):
        self.assertIn("        timeout-minutes: 55\n", step("Run exact compiled native inventory"))
        retention = (ROOT / '.github/actions/retain-ios-results/action.yml').read_text()
        self.assertIn("          .local-output/preflight-phone-appearance-*.png\n", retention)
        self.assertIn("          .local-output/ci-*/preflight-phone-appearance-*.png\n", retention)

    def test_host_capacity_preserves_the_package_check_command(self):
        source = step("Check source, specifications, and tests")
        self.assertIn("        timeout-minutes: 65\n", source)
        self.assertIn("        run: python3 tools/ci-ios.py run-phase --phase source -- ./tools/check.sh host\n", source)


if __name__ == "__main__":
    unittest.main()
