"""Test failure boundaries before the MCP process can serve tools."""

from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[2]


class SwiftLSPStartupTests(unittest.TestCase):
    def test_missing_index_fails_before_protocol_start(self):
        with tempfile.TemporaryDirectory(prefix="swift-lsp-") as directory:
            checkout = Path(directory)
            (checkout / "tools").mkdir()
            shutil.copy2(ROOT / "tools/swift-lsp-mcp.sh", checkout / "tools")
            (checkout / "node_modules").symlink_to(ROOT / "node_modules")
            try:
                result = subprocess.run(
                    ["bash", str(checkout / "tools/swift-lsp-mcp.sh")],
                    input="", capture_output=True, text=True, timeout=3, check=False,
                )
            except subprocess.TimeoutExpired:
                self.fail("MCP startup did not reject the missing iOS index")
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(result.stdout, "")
            self.assertIn("prepare-swift-lsp.sh", result.stderr)

    def test_unknown_argument_fails_without_protocol_output(self):
        result = subprocess.run(
            ["bash", str(ROOT / "tools/swift-lsp-mcp.sh"), "--unknown"],
            capture_output=True, text=True, timeout=3, check=False,
        )
        self.assertEqual(result.returncode, 2)
        self.assertEqual(result.stdout, "")
        self.assertIn("Usage:", result.stderr)

    def test_unknown_prepare_argument_fails_before_build(self):
        result = subprocess.run(
            ["bash", str(ROOT / "tools/prepare-swift-lsp.sh"), "--unknown"],
            capture_output=True, text=True, timeout=3, check=False,
        )
        self.assertEqual(result.returncode, 2)
        self.assertEqual(result.stdout, "")
        self.assertIn("Usage:", result.stderr)

    def test_invalid_index_fails_before_protocol_start(self):
        with tempfile.TemporaryDirectory(prefix="swift-lsp-") as directory:
            checkout = Path(directory)
            (checkout / "tools").mkdir()
            for name in ["swift-lsp-mcp.sh", "verify-swift-lsp.py"]:
                shutil.copy2(ROOT / "tools" / name, checkout / "tools")
            (checkout / "buildServer.json").write_text("{invalid")
            (checkout / ".compile").write_text("[]")
            result = subprocess.run(
                ["bash", str(checkout / "tools/swift-lsp-mcp.sh")],
                input="", capture_output=True, text=True, timeout=3, check=False,
            )
            self.assertNotEqual(result.returncode, 0)
            self.assertEqual(result.stdout, "")
            self.assertIn("state is invalid", result.stderr)


if __name__ == "__main__":
    unittest.main()
