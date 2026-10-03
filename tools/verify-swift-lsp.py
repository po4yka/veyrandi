"""Reject missing, relocated, or mismatched iOS language-server state."""

import json
from pathlib import Path
import subprocess


ROOT = Path(__file__).resolve().parents[1]


def verify():
    try:
        state = json.loads((ROOT / ".local-output/swift-lsp/index.json").read_text())
        server = json.loads((ROOT / "buildServer.json").read_text())
        database = ROOT / ".compile"
        expected_server = ROOT / ".local-output/swift-lsp/xcode-build-server/xcode-build-server"
        developer = subprocess.check_output(["xcode-select", "-p"], text=True).strip()
        if state["root"] != str(ROOT) or state["developerDirectory"] != developer:
            raise ValueError("checkout or selected Xcode changed")
        if server.get("argv") != [str(expected_server)] or not expected_server.is_file():
            raise ValueError("build-server executable differs")
        if server.get("version") != "1.3.0" or server.get("kind", "manual") != "manual":
            raise ValueError("build-server version or mode differs")
        index = Path(server["indexStorePath"])
        if not index.is_dir() or not database.is_file() or not database.stat().st_size:
            raise ValueError("index store or compiler database is missing")
    except (OSError, ValueError, KeyError, subprocess.CalledProcessError) as error:
        raise SystemExit(f"Swift LSP state is invalid ({error}). Run ./tools/prepare-swift-lsp.sh.")


if __name__ == "__main__":
    verify()
