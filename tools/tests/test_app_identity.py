"""AppIdentity constants must equal the matching project.yml build settings."""
import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
IDENTITY = ROOT / "Sources/VeyrandiCore/AppIdentity.swift"
PROJECT = ROOT / "project.yml"


def swift_constant(source, name):
    match = re.search(rf'static let {name}\s*=\s*"([^"]*)"', source)
    if match is None:
        raise AssertionError(f"AppIdentity.{name} literal not found")
    return match.group(1)


def app_target_setting(project, key):
    """Return the value of a build setting in the app target's base settings."""
    targets = project.split("\ntargets:\n", 1)[-1]
    app_block = re.search(r"^  Veyrandi:\n(.*?)(?=^  \S|^\S)", targets, re.MULTILINE | re.DOTALL)
    if app_block is None:
        raise AssertionError("Veyrandi target not found in project.yml")
    match = re.search(rf"^\s+{key}:\s*(.+?)\s*$", app_block.group(1), re.MULTILINE)
    if match is None:
        raise AssertionError(f"{key} not found in the Veyrandi target")
    return match.group(1)


class AppIdentityTests(unittest.TestCase):
    def setUp(self):
        self.identity = IDENTITY.read_text()
        self.project = PROJECT.read_text()

    def test_constants_match_project_settings(self):
        self.assertEqual(
            swift_constant(self.identity, "bundleIdentifier"),
            app_target_setting(self.project, "PRODUCT_BUNDLE_IDENTIFIER"))
        self.assertEqual(
            swift_constant(self.identity, "name"),
            app_target_setting(self.project, "INFOPLIST_KEY_CFBundleDisplayName"))
        self.assertEqual(
            swift_constant(self.identity, "name"),
            app_target_setting(self.project, "PRODUCT_NAME"))

    def test_the_app_is_in_the_finance_category(self):
        self.assertEqual(
            "public.app-category.finance",
            app_target_setting(self.project, "INFOPLIST_KEY_LSApplicationCategoryType"))

    def test_a_renamed_bundle_identifier_is_detected(self):
        renamed = self.project.replace(
            "PRODUCT_BUNDLE_IDENTIFIER: dev.po4yka.veyrandi\n",
            "PRODUCT_BUNDLE_IDENTIFIER: dev.po4yka.veyrandi2\n", 1)
        self.assertNotEqual(renamed, self.project)
        self.assertNotEqual(
            swift_constant(self.identity, "bundleIdentifier"),
            app_target_setting(renamed, "PRODUCT_BUNDLE_IDENTIFIER"))

    def test_a_renamed_display_name_is_detected(self):
        renamed = self.project.replace(
            "INFOPLIST_KEY_CFBundleDisplayName: Veyrandi\n",
            "INFOPLIST_KEY_CFBundleDisplayName: Veyrandi Beta\n", 1)
        self.assertNotEqual(renamed, self.project)
        self.assertNotEqual(
            swift_constant(self.identity, "name"),
            app_target_setting(renamed, "INFOPLIST_KEY_CFBundleDisplayName"))


if __name__ == "__main__":
    unittest.main()
