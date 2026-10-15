"""Execute the actual CI boot statement without a real device or native acceptance credit."""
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
    return workflow.split(f"      - name: {name}\n", 1)[1].split("\n      - name:", 1)[0]


class PhonePreflightTests(unittest.TestCase):
    def run_boot(self, getter=None):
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
            statement = step("Boot dedicated Simulator").split("        run: |\n", 1)[1]
            script = "\n".join(line[10:] for line in statement.splitlines())
            result = subprocess.run(["bash", "-e", "-o", "pipefail", "-c", script], cwd=root,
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

    def test_bad_getter_fails_and_terminates_only_owned_settings(self):
        result, calls, _, _ = self.run_boot(getter="unknown")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(calls[-1], ["simctl", "terminate", "exact-owned-phone", "com.apple.Preferences"])

    def test_full_phone_capacity_and_preflight_artifact_are_retained(self):
        self.assertIn("        timeout-minutes: 50\n", step("Run unit, UI, e2e, and screenshot comparisons"))
        self.assertIn("            .local-output/preflight-phone-appearance-*.png\n",
                      step("Retain test results and diagnostics"))

    def test_source_capacity_preserves_the_complete_check_command(self):
        source = step("Check source, specifications, and tests")
        self.assertIn("        timeout-minutes: 60\n", source)
        self.assertIn("        run: ./tools/check.sh\n", source)


if __name__ == "__main__":
    unittest.main()
