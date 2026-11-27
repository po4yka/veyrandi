#!/usr/bin/env python3
"""Run the Mac tests and keep grant tokens out of XCTest results."""

import argparse
import json
import os
from pathlib import Path
import plistlib
import platform
import re
import stat
import subprocess
import tempfile
import uuid


def request(executable, env, tool, arguments):
    message = {
        "jsonrpc": "2.0", "id": 1, "method": "tools/call",
        "params": {"name": tool, "arguments": arguments, "_meta": {
            "io.modelcontextprotocol/protocolVersion": "2026-07-28",
            "io.modelcontextprotocol/clientCapabilities": {},
        }},
    }
    result = subprocess.run(
        [executable, "mcp"], input=json.dumps(message) + "\n", text=True,
        capture_output=True, env=env, timeout=30, check=True,
    )
    if result.stderr:
        raise RuntimeError("The agent wrote to standard error")
    return json.loads(result.stdout)


def add_expense(executable, book, fifo):
    fd = os.open(fifo, os.O_RDONLY | os.O_NONBLOCK | os.O_NOFOLLOW)
    with os.fdopen(fd) as stream:
        info = os.fstat(fd)
        if not stat.S_ISFIFO(info.st_mode) or info.st_uid != os.getuid() or info.st_mode & 0o077:
            raise RuntimeError("The handoff requires an owner-only FIFO")
        token = stream.readline().strip()
    if not re.fullmatch(r"vyr_[a-zA-Z0-9_-]{43}", token):
        raise RuntimeError("Missing grant in handoff")
    env = dict(os.environ, VEYRANDI_AGENT_TOKEN=token, VEYRANDI_MAC_TEST_BOOK=str(uuid.UUID(book)))
    overview = request(executable, env, "overview", {})["result"]["structuredContent"]
    row = {"kind": "expense", "date": overview["today"], "account": overview["accounts"][0]["id"],
           "amount": "1.00", "note": "Agent expense"}
    result = request(executable, env, "add_records", {
        "operationId": str(uuid.uuid4()), "reason": "Mac UI test", "records": [row],
    })
    if result["result"].get("structuredContent", {}).get("status") != "committed":
        raise RuntimeError("The agent expense did not commit")
    return env


def grant_tests(plan, results, command, selection):
    products = plan.resolve().parent
    config = plistlib.loads(plan.read_bytes())
    target = config["VeyrandiMacUITests"]
    target["SystemAttachmentLifetime"] = "keepNever"
    target["UserAttachmentLifetime"] = "keepNever"
    target["PreferredScreenCaptureFormat"] = "screenshots"
    target["EnvironmentVariables"]["VEYRANDI_PRIVATE_GRANT_TESTS"] = "1"
    executable = Path(target["UITargetAppPath"].replace("__TESTROOT__", str(products))) / "Contents/MacOS/Veyrandi"
    with tempfile.NamedTemporaryFile(dir=products, suffix=".xctestrun") as private_run, \
            tempfile.TemporaryDirectory(prefix="veyrandi-grant-test-") as private_results:
        plistlib.dump(config, private_run)
        private_run.flush()
        bundle = Path(private_results) / "grants.xcresult"
        arguments = ["-xctestrun", private_run.name, "-only-testing:" + selection,
                     "-collect-test-diagnostics", "never", "-resultBundlePath", str(bundle)]
        granted = None
        with subprocess.Popen(command + arguments, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) as build:
            for line in build.stdout:
                print(re.sub(r"vyr_[a-zA-Z0-9_-]{43}", "[redacted]", line), end="", flush=True)
                handoff = re.search(r"VEYRANDI_AGENT_HANDOFF book=([a-fA-F0-9-]+) fifo=(.+)", line)
                if handoff:
                    granted = add_expense(executable, handoff[1], handoff[2].strip())
            status = build.wait()
        if bundle.exists():
            summary = json.loads(subprocess.check_output(
                ["xcrun", "xcresulttool", "get", "test-results", "summary", "--path", str(bundle)]))
            counts = {key: summary[key] for key in ("result", "passedTests", "failedTests", "skippedTests")}
            (results / "grants.json").write_text(json.dumps(counts, indent=2) + "\n", encoding="utf-8")
        if status:
            return status
        if not granted:
            raise RuntimeError("The test did not hand off a grant")
        reply = request(executable, granted, "overview", {})
        if reply.get("error", {}).get("data", {}).get("reason") != "token-revoked":
            raise RuntimeError("The agent accepted the revoked grant")
        print("The agent committed the expense and refused the revoked grant.")
        return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("xctestrun", type=Path)
    parser.add_argument("--results", type=Path, required=True)
    args = parser.parse_args()
    args.results.mkdir(parents=True, exist_ok=False)
    destination = f"platform=macOS,arch={platform.machine()}"
    command = ["xcodebuild", "test-without-building", "-destination", destination,
               "-parallel-testing-enabled", "NO"]
    selection = "VeyrandiMacUITests/MacAgentAccessTests"
    ledger = subprocess.run(command + ["-xctestrun", str(args.xctestrun), "-skip-testing:" + selection,
                                        "-resultBundlePath", str(args.results / "ledger.xcresult")])
    grant_status = grant_tests(args.xctestrun, args.results, command, selection)
    return ledger.returncode or grant_status


if __name__ == "__main__":
    raise SystemExit(main())
