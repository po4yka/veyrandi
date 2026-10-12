"""The package and the Xcode project must build with the same Swift 6.4 language settings."""
import json
import pathlib
import re
import subprocess
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
FEATURES = (
    "ExistentialAny",
    "MemberImportVisibility",
    "InternalImportsByDefault",
    "InferIsolatedConformances",
    "NonisolatedNonsendingByDefault",
    "ImmutableWeakCaptures",
)
# Xcode build settings for each feature; ImmutableWeakCaptures has none, so it is a compiler flag.
XCODE_SETTINGS = {
    "SWIFT_VERSION": '"6.0"',
    "SWIFT_STRICT_CONCURRENCY": "complete",
    "SWIFT_TREAT_WARNINGS_AS_ERRORS": '"YES"',
    "SWIFT_DEFAULT_ACTOR_ISOLATION": "nonisolated",
    "SWIFT_APPROACHABLE_CONCURRENCY": '"YES"',
    "SWIFT_UPCOMING_FEATURE_EXISTENTIAL_ANY": '"YES"',
    "SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY": '"YES"',
    "SWIFT_UPCOMING_FEATURE_INTERNAL_IMPORTS_BY_DEFAULT": '"YES"',
    "SWIFT_UPCOMING_FEATURE_INFER_ISOLATED_CONFORMANCES": '"YES"',
    "SWIFT_UPCOMING_FEATURE_NONISOLATED_NONSENDING_BY_DEFAULT": '"YES"',
}


def base_settings():
    """The `settings: base:` block of project.yml as written values."""
    text = (ROOT / "project.yml").read_text()
    block = re.search(r"^settings:\n  base:\n((?:    .*\n)+)", text, re.MULTILINE)
    if not block:
        raise AssertionError("project.yml has no settings.base block")
    lines = (line.strip() for line in block.group(1).splitlines())
    pairs = (line.split(":", 1) for line in lines if not line.startswith("#"))
    return {key: value.strip() for key, value in pairs}


class SwiftSettingsTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        result = subprocess.run(
            ["swift", "package", "dump-package", "--scratch-path", str(ROOT / ".local-output/swift-settings-test")],
            cwd=ROOT, capture_output=True, text=True, check=False, timeout=300,
        )
        if result.returncode != 0:
            raise AssertionError(result.stderr)
        cls.package = json.loads(result.stdout)

    def test_package_uses_swift_tools_6_4_and_language_mode_6(self):
        self.assertEqual("6.4.0", self.package["toolsVersion"]["_version"])
        self.assertEqual(["6"], self.package["swiftLanguageVersions"])

    def test_every_package_target_enables_each_upcoming_feature(self):
        for target in self.package["targets"]:
            with self.subTest(target=target["name"]):
                enabled = [
                    setting["kind"]["enableUpcomingFeature"]["_0"]
                    for setting in target["settings"]
                    if setting["tool"] == "swift" and "enableUpcomingFeature" in setting["kind"]
                ]
                self.assertEqual(sorted(FEATURES), sorted(enabled))

    def test_xcode_targets_use_the_same_language_settings(self):
        settings = base_settings()
        for key, value in XCODE_SETTINGS.items():
            with self.subTest(setting=key):
                self.assertEqual(value, settings.get(key))
        self.assertIn("-enable-upcoming-feature ImmutableWeakCaptures", settings.get("OTHER_SWIFT_FLAGS", ""))


if __name__ == "__main__":
    unittest.main()
