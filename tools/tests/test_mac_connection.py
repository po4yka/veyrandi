import os
from pathlib import Path
import shlex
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
            executable = root / "Contents/MacOS/Veyrandi"
            executable.parent.mkdir()
            grant = "11111111-2222-4333-8444-555555555555"
            executable.write_text(
                '#!/bin/sh\n'
                'test "$#" = 1 && test "$1" = register-agent || exit 1\n'
                'test "$(cat)" = sample-input || exit 1\n'
                f'printf "%s\\n" {grant}\n'
            )
            executable.chmod(0o700)
            for client in ("claude", "codex"):
                stub = root / client
                calls = root / f"{client}-calls"
                stub.write_text(
                    f'#!/bin/sh\necho "$*" >> {shlex.quote(str(calls))}\n'
                    'test "$2" != remove || exit 1\nprintf "%s\\n" "$@"\n'
                )
                stub.chmod(0o700)
                command = ["/bin/bash", resource.name, client]
                env = dict(os.environ, PATH=str(root) + os.pathsep + os.environ["PATH"])
                reply = subprocess.run(
                    command, input="sample-input\n", text=True, env=env, cwd=resource.parent,
                    capture_output=True, check=True,
                )
                expected = ["mcp", "add"] + (["--scope", "user", "--transport", "stdio"] if client == "claude" else [])
                expected += ["veyrandi", "--", str(executable.resolve()), "mcp", "--grant", grant]
                self.assertEqual(reply.stdout.splitlines(), expected)
                recorded = calls.read_text()
                removal = ["mcp remove --scope user veyrandi"] if client == "claude" else []
                self.assertEqual(recorded.splitlines(), removal + [" ".join(expected)])
                self.assertNotIn("sample-input", reply.stdout + reply.stderr)
                for invalid in ("", "\n", "different-input\n"):
                    refused = subprocess.run(
                        command, input=invalid, text=True, env=env, cwd=resource.parent, capture_output=True,
                    )
                    self.assertNotEqual(refused.returncode, 0)
                    self.assertEqual(refused.stdout, "")
                    self.assertEqual(calls.read_text(), recorded)
