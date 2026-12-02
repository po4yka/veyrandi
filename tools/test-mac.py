#!/usr/bin/env python3
"""Run the Mac tests and keep grant tokens out of XCTest results."""

import argparse
from contextlib import ExitStack
import json
import os
from pathlib import Path
import plistlib
import platform
import re
import runpy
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


def check_store_isolation(products):
    env = dict(os.environ, VEYRANDI_MAC_TEST_BOOK=str(uuid.uuid4()))
    env.pop("VEYRANDI_AGENT_TOKEN", None)
    for configuration, reason in (("Debug", "token-absent"), ("Release", "book-store")):
        executable = products / configuration / "Veyrandi.app/Contents/MacOS/Veyrandi"
        reply = request(executable, env, "overview", {})
        if reply.get("error", {}).get("data", {}).get("reason") != reason:
            raise RuntimeError(f"{configuration} did not return the expected store refusal")
    print("Debug reached the token check. Release refused the test book.")


def handoff_env(book, fifo):
    fd = os.open(fifo, os.O_RDONLY | os.O_NONBLOCK | os.O_NOFOLLOW)
    with os.fdopen(fd) as stream:
        info = os.fstat(fd)
        if not stat.S_ISFIFO(info.st_mode) or info.st_uid != os.getuid() or info.st_mode & 0o077:
            raise RuntimeError("The handoff requires an owner-only FIFO")
        token = stream.readline().strip()
    if not re.fullmatch(r"vyr_[a-zA-Z0-9_-]{43}", token):
        raise RuntimeError("Missing grant in handoff")
    return dict(os.environ, VEYRANDI_AGENT_TOKEN=token, VEYRANDI_MAC_TEST_BOOK=str(uuid.UUID(book)))


def add_records(executable, env, reason, notes, status):
    overview = request(executable, env, "overview", {})["result"]["structuredContent"]
    rows = [{"kind": "expense", "date": overview["today"], "account": overview["accounts"][0]["id"],
             "amount": f"{index}.00", "note": note} for index, note in enumerate(notes, start=1)]
    result = request(executable, env, "add_records", {
        "operationId": str(uuid.uuid4()), "reason": reason, "records": rows,
    })
    if result["result"].get("structuredContent", {}).get("status") != status:
        raise RuntimeError(f"The agent records did not get the status {status}")


def add_expense(executable, book, fifo):
    env = handoff_env(book, fifo)
    add_records(executable, env, "Mac UI test", ["Agent expense"], "committed")
    return env


def acknowledge(fifo):
    ack = Path(fifo).with_name(Path(fifo).name.replace("agent-handoff-", "agent-ack-"))
    with os.fdopen(os.open(ack, os.O_WRONLY | os.O_NONBLOCK | os.O_NOFOLLOW), "wb") as stream:
        stream.write(bytes([1]))


def write_with_windows_closed(executable, book, fifo):
    env = add_expense(executable, book, fifo)
    acknowledge(fifo)
    return env


def read_other_book(executable, book, fifo):
    env = handoff_env(book, fifo)
    overview = request(executable, env, "overview", {})["result"]["structuredContent"]
    if [account["name"] for account in overview["accounts"]] != ["1"]:
        raise RuntimeError("The agent did not get the book of its grant")
    add_records(executable, env, "Mac UI test", ["Agent expense"], "committed")
    records = request(executable, env, "search_records", {})["result"]["structuredContent"]["records"]
    if sorted(record.get("note") or "" for record in records) != ["77", "Agent expense"]:
        raise RuntimeError("The search did not return the records of the book of the grant")
    amounts = sorted(movement["amount"] for record in records for movement in record["movements"])
    if amounts != ["-1", "-7"]:
        raise RuntimeError("The search of a hidden window did not return the amounts")
    acknowledge(fifo)
    return env


def propose_first_account(executable, book, fifo):
    env = handoff_env(book, fifo)
    overview = request(executable, env, "overview", {})["result"]["structuredContent"]
    if overview["accounts"]:
        raise RuntimeError("The first account test requires an empty book")
    account, unit = str(uuid.uuid4()), str(uuid.uuid4())
    space = overview["book"]
    year, month, day = map(int, overview["today"].split("-"))
    operations = [
        {"kind": "account", "value": {"id": account, "name": "First cash", "type": "cash",
                                     "liquid": True, "inTotals": True}},
        {"kind": "unit", "value": {"id": unit, "account": {"space": space, "id": account}, "currency": "EUR"}},
        {"kind": "opening", "value": {"unit": {"space": space, "id": unit}, "amount": {"amount": "15", "currency": "EUR"},
                                     "day": {"year": year, "month": month, "day": day}}},
    ]
    result = request(executable, env, "apply", {
        "operationId": str(uuid.uuid4()), "reason": "First account", "operations": operations,
    })
    if result["result"].get("structuredContent", {}).get("status") != "proposed":
        raise RuntimeError("The first account did not become a proposal")
    return env


def propose_records(executable, book, fifo):
    env = handoff_env(book, fifo)
    add_records(executable, env, "Three lunches", ["Lunch 1", "Lunch 2", "Lunch 3"], "proposed")
    add_records(executable, env, "One taxi", ["Taxi"], "proposed")
    add_records(executable, env, "One coffee", ["Coffee"], "proposed")
    record = request(executable, env, "search_records", {})["result"]["structuredContent"]["records"][0]
    for reason in ("Remove an expense", "Remove it again"):
        result = request(executable, env, "trash_records", {
            "operationId": str(uuid.uuid4()), "reason": reason,
            "records": [{"id": record["id"], "revision": record["revision"]}],
        })
        if result["result"].get("structuredContent", {}).get("status") != "proposed":
            raise RuntimeError("The agent removal did not get the status proposed")
    return env


def queue_fault(action, book, account_test, fault_id, cleanup):
    if not account_test or account_test[0] != str(uuid.UUID(book)).upper():
        raise RuntimeError("A queue fault requires the synthetic first-account book")
    queue = (Path.home() / "Library/Containers/dev.po4yka.veyrandi.mac/Data/Library"
             / "Application Support/Veyrandi/UITests" / account_test[0] / "Automation/Proposals")
    path = queue / fault_id
    if action == "INSTALL":
        with path.open("xb") as invalid:
            cleanup.callback(path.unlink, missing_ok=True)
            invalid.write(b"{")
        subprocess.run(["/usr/bin/notifyutil", "-p", "dev.po4yka.veyrandi.mac.agent-change"], check=True)
    else:
        path.unlink()
    with os.fdopen(os.open(account_test[1], os.O_WRONLY | os.O_NONBLOCK | os.O_NOFOLLOW), "wb") as ack:
        ack.write(bytes([1]))


RESULT_RULES = runpy.run_path(str(Path(__file__).with_name("verify-test-results.py")))


def discover_tests(command, plan):
    with tempfile.TemporaryDirectory(prefix="veyrandi-mac-discovery-") as directory:
        output = Path(directory) / "tests.json"
        subprocess.run(command + ["-xctestrun", str(plan), "-enumerate-tests", "-test-enumeration-style", "flat",
                                  "-test-enumeration-format", "json", "-test-enumeration-output-path", str(output)],
                       check=True)
        discovery = json.loads(output.read_bytes())
    if discovery["errors"] or len(discovery["values"]) != 1:
        raise ValueError("Mac test discovery did not return a single plan")
    config = discovery["values"][0]
    if config["testPlan"] != "VeyrandiMac" or config["disabledTests"]:
        raise ValueError("The complete Mac test plan is required")
    leaves = []
    for item in config["enabledTests"]:
        bundle, identifier = item["identifier"].split("/", 1)
        leaves.append({"bundle": bundle, "identifier": identifier})
    RESULT_RULES["expected_cases"](leaves)
    return leaves


def result_data(bundle, kind):
    return json.loads(subprocess.check_output(
        ["xcrun", "xcresulttool", "get", "test-results", kind, "--path", str(bundle)]))


def verify_results(bundle, expected, summary):
    RESULT_RULES["verify"]("ui", summary, result_data(bundle, "tests"), expected)


def check_handoffs(received, agents):
    if sorted(marker for marker, _ in received) != sorted(agents):
        raise RuntimeError("The tests must hand off each grant exactly once")


def grant_tests(plan, results, command, selection, expected):
    products = plan.resolve().parent
    config = plistlib.loads(plan.read_bytes())
    target = config["VeyrandiMacUITests"]
    target["SystemAttachmentLifetime"] = "keepNever"
    target["UserAttachmentLifetime"] = "keepNever"
    target["PreferredScreenCaptureFormat"] = "screenshots"
    target["EnvironmentVariables"]["VEYRANDI_PRIVATE_GRANT_TESTS"] = "1"
    executable = Path(target["UITargetAppPath"].replace("__TESTROOT__", str(products))) / "Contents/MacOS/Veyrandi"
    with tempfile.NamedTemporaryFile(dir=products, suffix=".xctestrun") as private_run, \
            tempfile.TemporaryDirectory(prefix="veyrandi-grant-test-") as private_results, ExitStack() as cleanup:
        plistlib.dump(config, private_run)
        private_run.flush()
        bundle = Path(private_results) / "grants.xcresult"
        arguments = ["-xctestrun", private_run.name, "-only-testing:" + selection,
                     "-collect-test-diagnostics", "never", "-resultBundlePath", str(bundle)]
        granted = []
        account_test = None
        fault_id = str(uuid.uuid4()).upper() + ".json"
        agents = {"HANDOFF": add_expense, "PROPOSAL": propose_records, "ACCOUNT": propose_first_account,
                  "OTHERBOOK": read_other_book, "CLOSED": write_with_windows_closed}
        with subprocess.Popen(command + arguments, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) as build:
            for line in build.stdout:
                print(re.sub(r"vyr_[a-zA-Z0-9_-]{43}", "[redacted]", line), end="", flush=True)
                handoff = re.search(r"VEYRANDI_AGENT_(HANDOFF|PROPOSAL|ACCOUNT|OTHERBOOK|CLOSED) book=([a-fA-F0-9-]+) fifo=(.+)", line)
                if handoff:
                    book, fifo = handoff[2], handoff[3].strip()
                    granted.append((handoff[1], agents[handoff[1]](executable, book, fifo)))
                    if handoff[1] == "ACCOUNT":
                        account_test = (str(uuid.UUID(book)).upper(), fifo)
                fault = re.search(r"VEYRANDI_REVIEW_QUEUE_(INSTALL|REMOVE) book=([a-fA-F0-9-]+)", line)
                if fault:
                    queue_fault(fault[1], fault[2], account_test, fault_id, cleanup)
            status = build.wait()
        if bundle.exists() or status == 0:
            summary = result_data(bundle, "summary")
            counts = {key: summary[key] for key in ("result", "passedTests", "failedTests", "skippedTests")}
            (results / "grants.json").write_text(json.dumps(counts, indent=2) + "\n", encoding="utf-8")
        if status:
            return status
        verify_results(bundle, expected, summary)
        check_handoffs(granted, agents)
        for _, env in granted:
            reply = request(executable, env, "overview", {})
            if reply.get("error", {}).get("data", {}).get("reason") != "token-revoked":
                raise RuntimeError("The agent accepted a revoked grant")
        print("The agent committed the expense, made the proposals, and was refused after each revocation.")
        return 0


def require_debug_plan(path):
    with path.open("rb") as stream:
        target = plistlib.load(stream).get("VeyrandiMacUITests", {})
    if target.get("UITargetAppPath") != "__TESTROOT__/Debug/Veyrandi.app":
        raise ValueError("Mac window tests require the Debug app with isolated test books")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("path", type=Path, help="An xctestrun plan, or the Build/Products directory for --verify-stores")
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--results", type=Path)
    mode.add_argument("--verify-stores", action="store_true")
    mode.add_argument("--logic-results", type=Path, help="Run only the Mac unit tests and check their result")
    args = parser.parse_args()
    if args.verify_stores:
        check_store_isolation(args.path)
        return 0
    require_debug_plan(args.path)
    results = args.results or args.logic_results
    results.mkdir(parents=True, exist_ok=False)
    destination = f"platform=macOS,arch={platform.machine()}"
    command = ["xcodebuild", "test-without-building", "-destination", destination,
               "-parallel-testing-enabled", "NO"]
    if args.logic_results:
        logic = command + ["-only-testing:VeyrandiMacTests"]
        expected = discover_tests(logic, args.path)
        if {leaf["bundle"] for leaf in expected} != {"VeyrandiMacTests"}:
            raise ValueError("The Mac logic run must contain only the unit test bundle")
        bundle = results / "logic.xcresult"
        subprocess.run(logic + ["-xctestrun", str(args.path), "-resultBundlePath", str(bundle)], check=True)
        verify_results(bundle, expected, result_data(bundle, "summary"))
        return 0
    selection = "VeyrandiMacUITests/MacAgentAccessTests"
    leaves = discover_tests(command, args.path)
    private, standard = [], []
    for leaf in leaves:
        selector = leaf["bundle"] + "/" + leaf["identifier"]
        if selector.startswith(selection + "/"):
            private.append(leaf)
        else:
            standard.append(leaf)
    if not private or not any(leaf["bundle"] == "VeyrandiMacUITests" for leaf in standard):
        raise ValueError("The Mac plan must include both ledger window and grant tests")
    bundle = args.results / "ledger.xcresult"
    ledger = subprocess.run(command + ["-xctestrun", str(args.path), "-skip-testing:" + selection,
                                        "-resultBundlePath", str(bundle)])
    if ledger.returncode == 0:
        verify_results(bundle, standard, result_data(bundle, "summary"))
    grant_status = grant_tests(args.path, args.results, command, selection, private)
    return ledger.returncode or grant_status


if __name__ == "__main__":
    raise SystemExit(main())
