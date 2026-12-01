"""Retry the expired GitHub release redirect that mise 2026.11.7 treats as a download."""
import os
import re
import subprocess
import sys
from pathlib import Path
from urllib.parse import urlsplit


def install(arguments, *, fresh=False):
    env = {**os.environ, "MISE_LOG_HTTP": "1", "MISE_LOG_LEVEL": "info", "NO_COLOR": "1"}
    if fresh:
        env["MISE_DOWNLOAD_CACHE"] = "false"
    expired = False
    with subprocess.Popen(["mise", "install", *arguments], env=env, stdout=subprocess.PIPE,
                          stderr=subprocess.STDOUT, text=True, errors="replace") as process:
        for line in process.stdout:
            http = re.match(r"^(GET|HEAD|POST|PUT|PATCH|DELETE) (https?://\S+) (\d{3})\b", line)
            if http:
                url = urlsplit(http[2])
                if http[1] == "GET" and http[3] == "618" and (
                    url.hostname == "release-assets.githubusercontent.com"
                    or (url.hostname == "github.com" and "/releases/download/" in url.path)
                ):
                    expired = True
                continue
            print(line, end="", flush=True)
        return process.wait(), expired


def main():
    tools = os.environ["TOOLS"].split()
    if not tools or not all(re.fullmatch(r"[a-z][a-z0-9-]*", tool) for tool in tools):
        raise ValueError("Expected pinned project tool names.")
    # mise-action also checks parent directories for root, environment, and config lockfiles.
    cwd = Path.cwd()
    prefixes = ("mise", ".mise", ".config/mise", ".config/mise/config", ".config/mise/mise",
                ".config/mise/.mise", ".mise/config", ".mise/mise", ".mise/.mise",
                "mise/config", "mise/mise", "mise/.mise")
    locked = any(path.is_file() for parent in (cwd, *cwd.parents) for prefix in prefixes
                 for suffix in (".lock", ".*.lock") for path in parent.glob(prefix + suffix))
    arguments = ["--locked", *tools] if locked else tools
    status, expired = install(arguments)
    if not expired:
        return status
    if status == 0:
        sys.exit("The installer accepted an expired GitHub response.")
    print("GitHub returned an expired release redirect. Fetching once more.", flush=True)
    status, expired = install(arguments, fresh=True)
    return status or int(expired)


if __name__ == "__main__":
    sys.exit(main())
