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
                calls = resource.parent / "calls"
                calls.write_text("")
                stub.write_text(
                    '#!/bin/sh\necho "$*" >> calls\ntest "$2" != get || exit 1\nprintf "%s\\n" "$@"\n'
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
                lookup = ["mcp get veyrandi"] if client == "claude" else []
                self.assertEqual(recorded.splitlines(), lookup + [" ".join(expected)])
                self.assertNotIn("sample-input", reply.stdout + reply.stderr + recorded)
                for invalid in ("", "\n", "different-input\n"):
                    refused = subprocess.run(
                        command, input=invalid, text=True, env=env, cwd=resource.parent, capture_output=True,
                    )
                    self.assertNotEqual(refused.returncode, 0)
                    self.assertEqual(refused.stdout, "")
                    self.assertIn("Nothing was changed.", refused.stderr)
                    self.assertEqual(calls.read_text(), recorded)

    def test_claude_replacement_preserves_the_previous_registration_on_failure(self):
        with tempfile.TemporaryDirectory(prefix="reconnect test ' ") as folder:
            root = Path(folder)
            resource = root / "Contents/Resources/connect-agent.sh"
            resource.parent.mkdir(parents=True)
            resource.write_bytes(SCRIPT.read_bytes())
            executable = root / "Contents/MacOS/Veyrandi"
            executable.parent.mkdir()
            previous = "11111111-2222-4333-8444-555555555555"
            current = "11111111-2222-4333-8444-666666666666"
            executable.write_text(
                '#!/bin/sh\ntest "$(cat)" = sample-input || exit 1\n'
                f'echo {current}\n'
            )
            executable.chmod(0o700)
            client = root / "claude"
            client.write_text(
                '''#!/bin/bash
set -eu
echo "$*" >> calls
case "$2" in
    get)
        echo "  Scope: User config (available in all your projects)"
        echo "  Type: stdio"
        echo "  Command: $HOST_PATH"
        echo "  Args: mcp --grant $(cat registration)" ;;
    remove)
        test "$*" = "mcp remove --scope user veyrandi" || exit 2
        test "$FAIL" != remove || exit 3
        rm registration ;;
    add)
        test "$3 $4 $5 $6 $7" = "--scope user --transport stdio veyrandi" || exit 4
        test "$9" = "$HOST_PATH" || exit 5
        test "$FAIL" != both || exit 6
        test "$FAIL" != add || test "${12}" != "$CURRENT" || exit 7
        echo "${12}" > registration ;;
    *) exit 8 ;;
esac
'''
            )
            client.chmod(0o700)
            registration = root / "registration"
            for failure in ("add", "remove", "unknown", "both", "none"):
                with self.subTest(failure=failure):
                    registration.write_text(previous)
                    host = str(executable.resolve()) if failure != "unknown" else "other"
                    env = dict(os.environ, PATH=str(root) + os.pathsep + os.environ["PATH"],
                               HOST_PATH=host, FAIL=failure, CURRENT=current)
                    reply = subprocess.run(
                        ["/bin/bash", resource, "claude"], input="sample-input\n", text=True,
                        cwd=root, env=env, capture_output=True,
                    )
                    self.assertEqual(reply.returncode == 0, failure == "none")
                    self.assertNotIn("sample-input", reply.stdout + reply.stderr + (root / "calls").read_text())
                    if failure == "both":
                        self.assertIn("Could not restore", reply.stderr)
                        self.assertNotIn("was restored", reply.stderr)
                    else:
                        self.assertEqual(registration.read_text().strip(), current if failure == "none" else previous)
                        self.assertEqual("was restored" in reply.stderr, failure == "add")
