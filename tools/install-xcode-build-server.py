"""Install the hash-checked build server into the checkout's ignored tool cache."""

import hashlib
import io
import json
from pathlib import Path
import tarfile
import tempfile
import urllib.request


ROOT = Path(__file__).resolve().parents[1]
PIN = json.loads((ROOT / "tools/swift-lsp-dependencies.json").read_text())["buildServer"]
CACHE = ROOT / ".local-output/swift-lsp"
TARGET = CACHE / "xcode-build-server"


def install():
    CACHE.mkdir(parents=True, exist_ok=True)
    marker = TARGET / ".archive-sha256"
    if TARGET.exists():
        if not marker.is_file() or marker.read_text().strip() != PIN["sha256"]:
            raise SystemExit("Build-server cache differs from its pin. Inspect it before removal.")
        return
    with urllib.request.urlopen(PIN["archive"], timeout=60) as response:
        archive = response.read()
    if hashlib.sha256(archive).hexdigest() != PIN["sha256"]:
        raise SystemExit("Build-server archive checksum mismatch; nothing installed.")
    with tempfile.TemporaryDirectory(dir=CACHE, prefix="install-") as directory:
        with tarfile.open(fileobj=io.BytesIO(archive), mode="r:gz") as bundle:
            # All bytes are pinned; the data filter also rejects unsafe members.
            bundle.extractall(directory, filter="data")
        entries = list(Path(directory).iterdir())
        if len(entries) != 1 or not (entries[0] / "xcode-build-server").is_file():
            raise SystemExit("Unexpected build-server archive structure.")
        (entries[0] / ".archive-sha256").write_text(PIN["sha256"] + "\n")
        entries[0].rename(TARGET)


if __name__ == "__main__":
    install()
