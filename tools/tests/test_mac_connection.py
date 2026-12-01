import os
from pathlib import Path
import subprocess
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parents[2] / "Mac/Resources/connect-agent.sh"


class MacConnectionTests(unittest.TestCase):
    def test_registration_reads_the_token_separately_from_the_command(self):
        with tempfile.TemporaryDirectory(prefix="agent test ' ") as folder:
            root = Path(folder)
            resource = root / "Contents/Resources/connect-agent.sh"
            resource.parent.mkdir(parents=True)
            resource.write_bytes(SCRIPT.read_bytes())
            for client in ("claude", "codex"):
                stub = root / client
                stub.write_text('#!/bin/sh\nprintf "%s\\n" "$@"\n')
                stub.chmod(0o700)
                command = ["/bin/bash", str(resource), client]
                env = dict(os.environ, PATH=str(root) + os.pathsep + os.environ["PATH"])
                reply = subprocess.run(command, input="sample-input\n", text=True, env=env,
                                       capture_output=True, check=True)
                expected = ["mcp", "add"] + (["--transport", "stdio"] if client == "claude" else [])
                expected += ["veyrandi", "--env", "VEYRANDI_AGENT_TOKEN=sample-input", "--",
                             str(resource.parent / "../MacOS/Veyrandi"), "mcp"]
                self.assertEqual(reply.stdout.splitlines(), expected)
                self.assertNotIn("sample-input", reply.stderr)
                for empty in ("", "\n"):
                    refused = subprocess.run(command, input=empty, text=True, env=env, capture_output=True)
                    self.assertNotEqual(refused.returncode, 0)
                    self.assertEqual(refused.stdout, "")
