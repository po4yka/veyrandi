"""Repository rules over configuration, layout, and documents (docs/rules.md, Repository rules).

Each rule reads files under a root and returns one finding for each break, with the next step and the
document that owns the rule. The tests run each rule on this repository, on a bad sample, and on a good sample.
"""
from __future__ import annotations

import json
import re
import sys
import tempfile
import tomllib
import unittest
from collections.abc import Callable
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
import swift_rules  # noqa: E402
import swift_sources  # noqa: E402

Finding = list[str]
RULES: dict[str, Callable[[Path], Finding]] = {}
TEST_DIRECTORIES = ("Tests", "UITests", "E2ETests", "SnapshotTests", "MacUITests")
GATE_FILES = ("tools/check.sh", "tools/lint.sh", "tools/test-ios.sh", "tools/ci-ios.py")


def rule(name: str) -> Callable[[Callable[[Path], Finding]], Callable[[Path], Finding]]:
    def register(function: Callable[[Path], Finding]) -> Callable[[Path], Finding]:
        RULES[name] = function
        return function
    return register


def text(root: Path, path: str) -> str:
    file = root / path
    return file.read_text(encoding="utf-8") if file.exists() else ""


def workflows(root: Path) -> dict[str, str]:
    folder = root / ".github" / "workflows"
    return {f".github/workflows/{p.name}": p.read_text(encoding="utf-8") for p in sorted(folder.glob("*.yml"))}


@rule("dev-warning")
def dev_warning(root: Path) -> Finding:
    blocks = {}
    for path in ("README.md", "AGENTS.md", "CLAUDE.md"):
        lines = text(root, path).splitlines()
        start = next((i for i, line in enumerate(lines) if line.startswith("> [!WARNING]")), None)
        if start is None:
            return [f"{path}: the in-development warning is missing. Copy it from AGENTS.md (AGENTS.md, top)."]
        end = next((i for i in range(start, len(lines)) if not lines[i].startswith(">")), len(lines))
        blocks[path] = lines[start:end]
    if len({tuple(block) for block in blocks.values()}) > 1:
        return ["README.md, AGENTS.md and CLAUDE.md: the in-development warnings differ. Make them equal (AGENTS.md, top)."]
    return []


@rule("deployment-target")
def deployment_target(root: Path) -> Finding:
    project = text(root, "project.yml")
    found: dict[str, set[str]] = {"iOS": set(), "macOS": set()}
    option = re.search(r"^  deploymentTarget:\n    iOS: \"([\d.]+)\"", project, re.MULTILINE)
    if option:
        found["iOS"].add(option.group(1))
    for platform, value in re.findall(r"^    platform: (iOS|macOS)\n    deploymentTarget: \"([\d.]+)\"", project,
                                      re.MULTILINE):
        found[platform].add(value)
    for name, (major, minor) in swift_rules.deployment_floors(text(root, "Package.swift")).items():
        found[name].add(f"{major}.{minor}")
    stated = re.search(r"The deployment targets are iOS ([\d.]+) and macOS ([\d.]+)\.", text(root, "AGENTS.md"))
    if stated:
        found["iOS"].add(stated.group(1))
        found["macOS"].add(stated.group(2))
    else:
        return ["AGENTS.md: the deployment target sentence is missing (AGENTS.md, Apple and data boundaries)."]
    return [f"{name}: the deployment targets differ: {', '.join(sorted(values))}. Make project.yml, Package.swift and "
            "AGENTS.md equal (AGENTS.md, Apple and data boundaries)." for name, values in found.items() if len(values) > 1]


@rule("signing-local")
def signing_local(root: Path) -> Finding:
    pattern = re.compile(r"\b(?:DEVELOPMENT_TEAM|PROVISIONING_PROFILE(?:_SPECIFIER)?)\s*[:=]\s*\"?[A-Za-z0-9]")
    findings = [f"{path}: a signing team or profile is set. Keep it in config/Local.xcconfig (AGENTS.md, Apple and "
                "data boundaries)." for path in ("project.yml", "Veyrandi.xcodeproj/project.pbxproj")
                if pattern.search(text(root, path))]
    findings += [f"{path}: sign the installed test app ad hoc with CODE_SIGN_IDENTITY=- and an empty DEVELOPMENT_TEAM "
                 "(docs/testing.md)." for path in ("tools/test-ios.sh", "tools/ci-ios.py")
                 if "CODE_SIGN_IDENTITY=-" not in text(root, path) or "DEVELOPMENT_TEAM=" not in text(root, path)]
    return findings


@rule("test-lint-config")
def test_lint_config(root: Path) -> Finding:
    findings = []
    project = text(root, "project.yml")
    for directory in TEST_DIRECTORIES:
        if not (root / directory).is_dir():
            continue
        link = root / directory / ".swiftlint.yml"
        if not link.is_symlink() or Path(link.readlink()).as_posix() != "../config/swiftlint-tests.yml":
            findings.append(f"{directory}/.swiftlint.yml: link it to ../config/swiftlint-tests.yml "
                            "(docs/code-quality.md, Size and complexity budgets).")
        if re.search(rf"^\s+- {directory}\s*$", project, re.MULTILINE) or re.search(
                rf"^\s+- path: {directory}\n(?!\s+excludes: \[[^\]]*\.swiftlint\.yml)", project, re.MULTILINE):
            findings.append(f"project.yml: exclude .swiftlint.yml from the {directory} source "
                            "(docs/code-quality.md, Size and complexity budgets).")
    return findings


def workflow_job_blocks(body: str) -> dict[str, str]:
    body = body.partition("\njobs:\n")[2]
    parts = re.split(r"^  ([a-z][a-z0-9-]*):\n", body, flags=re.MULTILINE)
    return dict(zip(parts[1::2], parts[2::2], strict=True))


@rule("workflow-runner")
def workflow_runner(root: Path) -> Finding:
    findings = []
    for path, body in workflows(root).items():
        for name, block in workflow_job_blocks(body).items():
            linux = path != ".github/workflows/ci.yml" or name in {"route", "portable", "analysis-plan", "finalize", "gate"}
            expected = "ubuntu-latest" if linux else "xcode-27"
            runner = re.search(r"^    runs-on: (.+)$", block, re.MULTILINE)
            if not runner or runner[1] != expected:
                findings.append(f"{path}: use {expected} for {name} (docs/ci.md).")
    return findings


@rule("workflow-permissions")
def workflow_permissions(root: Path) -> Finding:
    findings = []
    for path, body in workflows(root).items():
        top = re.search(r"^permissions:(.*(?:\n  .+)*)", body, re.MULTILINE)
        if not top or top.group(1).strip() not in ("{}", "contents: read"):
            findings.append(f"{path}: set the top-level permissions to contents: read or {{}} (docs/ci.md).")
        if "write-all" in body:
            findings.append(f"{path}: remove write-all (docs/ci.md).")
    return findings


@rule("workflow-triggers")
def workflow_triggers(root: Path) -> Finding:
    findings = []
    for path, body in workflows(root).items():
        if re.search(r"^\s+paths(?:-ignore)?:", body, re.MULTILINE):
            findings.append(f"{path}: remove the path filter; every change runs the gate (docs/ci.md).")
        for forbidden in ("github/codeql-action", "actions/dependency-review-action", "gh pr merge", "--auto"):
            if forbidden in body:
                findings.append(f"{path}: remove {forbidden}; no workflow scans code or merges a pull request "
                                "(docs/dependency-security.md).")
    return findings


@rule("action-pins")
def action_pins(root: Path) -> Finding:
    table = dict(re.findall(r"^\| `([\w./-]+)`[^|]*\| (v[\w.]+) \| `[0-9a-f]{40}` \|", text(root, "docs/ci.md"), re.M))
    shas = dict(re.findall(r"^\| `([\w./-]+)`[^|]*\| v[\w.]+ \| `([0-9a-f]{40})` \|", text(root, "docs/ci.md"), re.M))
    findings = []
    used: set[str] = set()
    files = {**workflows(root), **{str(p.relative_to(root)): p.read_text(encoding="utf-8")
                                   for p in sorted((root / ".github/actions").glob("*/action.yml"))}}
    for path, body in files.items():
        for action, sha, release in re.findall(r"uses:\s*([\w.-]+/[\w./-]+)@(\S+)(?:\s+#\s*(\S+))?", body):
            used.add(action)
            if not re.fullmatch(r"[0-9a-f]{40}", sha):
                findings.append(f"{path}: pin {action} to a full commit (docs/ci.md).")
            elif shas.get(action) != sha or table.get(action) != release:
                findings.append(f"{path}: {action}@{sha} {release} differs from the docs/ci.md pin table. "
                                "Update the table or the pin (docs/ci.md).")
    findings += [f"docs/ci.md: {action} is in the pin table, but no workflow uses it. Remove the row."
                 for action in sorted(set(table) - used)]
    return findings


@rule("dependency-updates")
def dependency_updates(root: Path) -> Finding:
    findings = []
    dependabot = text(root, ".github/dependabot.yml")
    ecosystems = set(re.findall(r"package-ecosystem:\s*(\S+)", dependabot))
    if ecosystems != {"npm", "github-actions"}:
        findings.append(f".github/dependabot.yml: ecosystems {sorted(ecosystems)}; keep npm and github-actions only "
                        "(docs/dependency-security.md).")
    if dependabot.count("default-days: 7") != len(re.findall(r"package-ecosystem:", dependabot)):
        findings.append(".github/dependabot.yml: give each ecosystem a 7-day cooldown (docs/dependency-security.md).")
    renovate = json.loads(text(root, ".github/renovate.json") or "{}")
    if renovate.get("automerge") is not False or renovate.get("minimumReleaseAge") != "7 days":
        findings.append(".github/renovate.json: keep automerge false and a 7-day minimum release age "
                        "(docs/dependency-security.md).")
    return findings


@rule("exact-versions")
def exact_versions(root: Path) -> Finding:
    findings = [f"project.yml: {key} is a version range. Use exactVersion (docs/dependency-security.md)."
                for key in re.findall(r"^\s+(from|branch|minorVersion|majorVersion|revision|minVersion):",
                                      text(root, "project.yml"), re.MULTILINE)]
    package = json.loads(text(root, "package.json") or "{}")
    for section in ("dependencies", "devDependencies"):
        findings += [f"package.json: {name} {version} is a range. Use an exact version (docs/dependency-security.md)."
                     for name, version in package.get(section, {}).items() if not re.fullmatch(r"\d+\.\d+\.\d+", version)]
    if re.search(r"\.package\([^)]*\b(?:from|branch|\.upToNext\w+)\s*:", text(root, "Package.swift")):
        findings.append("Package.swift: use an exact package version (docs/dependency-security.md).")
    return findings


@rule("tool-versions")
def tool_versions(root: Path) -> Finding:
    tools = tomllib.loads(text(root, ".mise.toml") or "").get("tools", {})
    expected = {
        "tools/check.sh": [f"Version: {tools.get('xcodegen')}", f"v{tools.get('node')}"],
        "tools/lint.sh": [f"'{tools.get('swiftlint')}'"],
        "tools/analyze.sh": [f"'{tools.get('swiftlint')}'"],
    }
    findings = [f"{path}: the version check differs from .mise.toml ({value}). Update it (docs/dependency-security.md)."
                for path, values in expected.items() for value in values if value not in text(root, path)]
    engines = json.loads(text(root, "package.json") or "{}").get("engines", {}).get("node", "")
    if f">={tools.get('node')}" not in engines:
        findings.append("package.json: engines.node differs from .mise.toml. Update it (docs/dependency-security.md).")
    return findings


@rule("swiftlint-analyzer")
def swiftlint_analyzer(root: Path) -> Finding:
    block = re.search(r"^analyzer_rules:\n((?:  - .+\n)+)", text(root, ".swiftlint.yml"), re.MULTILINE)
    rules = re.findall(r"- (\S+)", block.group(1)) if block else []
    return [] if rules == ["unused_import"] else [
        f".swiftlint.yml: analyzer_rules {rules}; keep unused_import only (docs/code-quality.md, Semantic analysis)."]


@rule("module-graph")
def module_graph(root: Path) -> Finding:
    package = text(root, "Package.swift")
    package = re.sub(r'\.product\(\s*name:\s*"(\w+)"\s*,\s*package:\s*"[^"]+"\s*\)', r'"External\1"', package)
    targets = {}
    for name, rest in re.findall(r"\.(?:target|executableTarget)\(\s*name: \"(\w+)\"(.*?)\)\s*,\s*(?=\.|\])",
                                       package, re.DOTALL):
        deps = re.search(r"dependencies: \[([^\]]*)\]", rest)
        targets[name] = set(re.findall(r'"(\w+)"', deps.group(1))) if deps else set()
    diagram = re.search(r"```mermaid\n(.*?)```", text(root, "docs/architecture/module-contracts.md"), re.DOTALL)
    edges: set[tuple[str, str]] = set()
    nodes: set[str] = set()
    for left, right in re.findall(r"(\w+)(?:\[[^\]]*\])?\s*-->\s*(\w+)", diagram.group(1) if diagram else ""):
        source, target = f"Veyrandi{left}", f"Veyrandi{right}"
        nodes.update(name for name in (source, target) if name in targets)
        if source in targets and right.startswith("External"):
            edges.add((source, right))
        elif source in targets and target in targets:
            edges.add((source, target))
    expected = {(name, dep) for name, deps in targets.items() for dep in deps}
    findings = [f"docs/architecture/module-contracts.md: the diagram has no node for {name}. Add it with its "
                "dependencies from Package.swift." for name in sorted(set(targets) - nodes)]
    findings += [f"docs/architecture/module-contracts.md: the diagram misses {a} --> {b} from Package.swift."
                 for a, b in sorted(expected - edges)]
    findings += [f"docs/architecture/module-contracts.md: Package.swift has no dependency {a} --> {b}. Remove the arrow."
                 for a, b in sorted(edges - expected)]
    return findings


@rule("package-tests")
def package_tests(root: Path) -> Finding:
    package = text(root, "Package.swift")
    sources = set(re.findall(r"\.(?:target|executableTarget)\(\s*name: \"(\w+)\"", package))
    tested = set()
    for block in re.findall(r"\.testTarget\((.*?)\)\s*,\s*(?=\.|\])", package, re.DOTALL):
        deps = re.search(r"dependencies: \[([^\]]*)\]", block)
        tested |= set(re.findall(r"\"(\w+)\"", deps.group(1))) if deps else set()
    return [f"Package.swift: no test target depends on {name}. Add its contract tests "
            "(docs/architecture/module-contracts.md)." for name in sorted(sources - tested)]


@rule("gate-scripts")
def gate_scripts(root: Path) -> Finding:
    findings = []
    for path in (*GATE_FILES, *workflows(root)):
        body = text(root, path)
        if re.search(r"(?<![\w./-])axe\s+(?!agent)\w", body):
            findings.append(f"{path}: AXe is never part of a test gate (docs/testing.md).")
        if "test-storekit.sh" in body:
            findings.append(f"{path}: run tools/test-storekit.sh by hand only (docs/testing.md).")
        if re.search(r"\baxe\s+agent\b", body):
            findings.append(f"{path}: never run the axe agent subcommand (AGENTS.md, Read by task).")
        if re.search(r"xcodebuild[^\n]*(?:-warnings-as-errors|SWIFT_TREAT_WARNINGS_AS_ERRORS=)", body):
            findings.append(f"{path}: Xcode settings own warnings as errors; do not pass it to xcodebuild "
                            "(docs/code-quality.md, Semantic analysis).")
    findings += [f"{path}: CI calls tools/ci-ios.py, not tools/test-ios.sh (docs/testing.md)."
                 for path in ("tools/ci-ios.py", *workflows(root)) if "test-ios.sh" in text(root, path)]
    return findings


@rule("no-html-design")
def no_html_design(root: Path) -> Finding:
    return [f"{path.relative_to(root)}: SwiftUI is the only design source; remove the HTML file "
            "(docs/development-workflow.md)." for folder in ("docs/design", "docs/specs", "Sources", "App")
            for path in sorted((root / folder).rglob("*.html"))]


@rule("cloudkit-container")
def cloudkit_container(root: Path) -> Finding:
    source = text(root, "Sources/VeyrandiIntegrations/Sync/CloudKitSyncTransport.swift")
    match = re.search(r"containerIdentifier = \"([^\"]+)\"", source)
    identifier = match.group(1) if match else None
    findings = []
    for path in ("App/Veyrandi.entitlements", "Mac/VeyrandiMac.entitlements"):
        containers = set(re.findall(r"<string>(iCloud\.[^<]+)</string>", text(root, path)))
        if containers != {identifier}:
            findings.append(f"{path}: the iCloud containers {sorted(containers)} differ from "
                            f"CloudKitSyncTransport.containerIdentifier (docs/architecture/storage-and-sync.md).")
    return findings


@rule("bundled-fonts")
def bundled_fonts(root: Path) -> Finding:
    folder = root / "Sources/VeyrandiPresentation/Resources/Fonts"
    expected = {f"Allo-{face}.otf" for face in ("Regular", "Medium", "SemiBold", "Bold")} | {"OFL.txt"}
    found = {p.name for p in folder.iterdir()} if folder.is_dir() else set()
    return [] if found == expected else [
        f"Sources/VeyrandiPresentation/Resources/Fonts: {sorted(found)}; keep the four Allo faces and OFL.txt "
        "(docs/design/spec/02-native-foundation-and-identity.md)."]


@rule("app-icon-set")
def app_icon_set(root: Path) -> Finding:
    project = text(root, "project.yml")
    plists = "".join(p.read_text(encoding="utf-8") for p in sorted((root / "App").glob("*.plist")))
    target, declared = "", []
    for line in project.splitlines():
        if header := re.match(r"  (\w+):$", line):
            target = header[1]
        if names := re.search(r"ALTERNATE_APPICON_NAMES:\s*(.+)", line):
            declared += [(target, name) for name in names[1].strip('"').split()]
    source = text(root, "Sources/VeyrandiUI/Preferences/NativeAppIcon.swift")
    block = re.search(r"var alternateName[^{]*\{(.*?)\n    \}", source, re.DOTALL)
    offered = re.findall(r'case \.\w+: "(\w+)"', block[1] if block else "")
    documents = all((root / "App" / f"{name}.icon" / "icon.json").is_file() for name in offered)
    if (sorted(declared) != sorted(("Veyrandi", name) for name in offered) or not documents
            or re.search(r"INCLUDE_ALL_APPICON_ASSETS:\s*\"?YES", project) or "CFBundleAlternateIcons" in plists):
        return ["project.yml: the iOS target names the alternate app icons of NativeAppIcon.swift, each with its "
                "document in App, and no other target names one "
                "(docs/design/spec/03-information-architecture.md)."]
    return []


FAMILIES = {"small": "systemSmall", "medium": "systemMedium", "large": "systemLarge", "inline": "accessoryInline",
            "circular": "accessoryCircular", "rectangular": "accessoryRectangular"}


@rule("widget-families")
def widget_families(root: Path) -> Finding:
    findings = []
    for name, families in re.findall(r"^\| ([A-Z][a-z]+(?: [a-z]+)?) \| ([a-z ,;]+) \|", text(root, "docs/design/spec/16-widgets.md"),
                                     re.MULTILINE):
        path = f"Widgets/{name.title().replace(' ', '')}Widget.swift"
        source = text(root, path)
        declaration = r"\.supportedFamilies\(\[([^\]]*)\]\)"
        declarations = re.findall(declaration, source)
        split = re.search(r"#if os\(macOS\)\s*" + declaration + r"\s*#else\s*" + declaration + r"\s*#endif", source)
        unknown = [word for word in re.findall(r"[a-z]+", families) if word not in FAMILIES]
        if unknown:
            findings.append(f"docs/design/spec/16-widgets.md: {name} names an unknown family {unknown[0]}.")
            continue
        stated = {FAMILIES[word] for word in re.findall(r"[a-z]+", families)}
        expected = [stated]
        if split:
            expected.insert(0, {family for family in stated if family.startswith("system")})
        if [set(re.findall(r"\.(\w+)", group)) for group in declarations] != expected:
            findings.append(f"{path}: the supported families differ from the table in "
                            "docs/design/spec/16-widgets.md. Make them equal.")
    return findings


@rule("catalog-count")
def catalog_count(root: Path) -> Finding:
    findings = []
    counts = {}
    for kind, path, stated in (("features", "docs/features/README.md", r"catalog: (\d+) features"),
                               ("journeys", "docs/journeys/README.md", r"journeys: (\d+) paths")):
        body = text(root, path)
        rows = re.findall(r"^\| [FJ]-\d+ \| \[[^\]]*\]\(([^)]+)\)", body, re.MULTILINE)
        counts[kind] = len(rows)
        claim = re.search(stated, body)
        if not claim or int(claim.group(1)) != len(rows):
            findings.append(f"{path}: the stated count differs from the {len(rows)} rows. Update it.")
        findings += [f"{path}: {row} does not exist." for row in rows if not (root / path).parent.joinpath(row).exists()]
    claim = re.search(r"All (\d+) features and (\d+) journeys", text(root, "docs/product-decisions.md"))
    if not claim or (int(claim.group(1)), int(claim.group(2))) != (counts["features"], counts["journeys"]):
        findings.append("docs/product-decisions.md: the feature and journey counts differ from the registries.")
    return findings


@rule("doc-links")
def doc_links(root: Path) -> Finding:
    documents = [root / name for name in ("AGENTS.md", "CLAUDE.md", "README.md", "DESIGN.md")]
    documents += sorted((root / "docs").rglob("*.md"))
    findings = []
    for document in documents:
        if not document.exists():
            continue
        body = re.sub(r"```.*?```", "", document.read_text(encoding="utf-8"), flags=re.DOTALL)
        for target in re.findall(r"\]\(([^)\s]+)\)", body):
            path = target.split("#")[0]
            if path and not re.match(r"[a-z]+:", target) and not (document.parent / path).exists():
                findings.append(f"{document.relative_to(root)}: the link {target} has no target. Fix it.")
    return findings


REASON_APIS = {
    "NSPrivacyAccessedAPICategoryUserDefaults": r"\bUserDefaults\b|@AppStorage\b",
    "NSPrivacyAccessedAPICategoryFileTimestamp": r"\b(?:creationDate|modificationDate|contentModificationDate\w*|"
                                                 r"creationDateKey|attributesOfItem|fileModificationDate)\b|"
                                                 r"\b(?:stat|lstat|fstat|fstatat)\s*\(",
    "NSPrivacyAccessedAPICategorySystemBootTime": r"\bsystemUptime\b|\bmach_absolute_time\b",
    "NSPrivacyAccessedAPICategoryDiskSpace": r"\bvolumeAvailableCapacity\w*|\bsystemFreeSize\b",
    "NSPrivacyAccessedAPICategoryActiveKeyboards": r"\bactiveInputModes\b",
}


SHARE_INPUTS = (
    "Share",
    "Widgets/Shared/NativeFailureLogSink.swift",
    "Sources/VeyrandiPersistence/Store/NativeCaptureEntryFiles.swift",
)
SHARE_MODULES = ("VeyrandiCore", "VeyrandiApplication")


@rule("privacy-reasons")
def privacy_reasons(root: Path) -> Finding:
    findings = []
    for manifest, folders in (("App/PrivacyInfo.xcprivacy", ("App", "Sources")),
                              ("Widgets/PrivacyInfo.xcprivacy", ("Widgets",)),
                              ("Share/PrivacyInfo.xcprivacy", SHARE_INPUTS + tuple(f"Sources/{m}" for m in SHARE_MODULES)),
                              ("Mac/PrivacyInfo.xcprivacy", ("Mac",) + tuple(
                                  f"Sources/Veyrandi{module}" for module in
                                  ("Core", "Application", "Persistence", "Integrations")))):
        declared = text(root, manifest)
        for folder in folders:
            entry = root / folder
            for path in [entry] if entry.is_file() else sorted(entry.rglob("*.swift")):
                source = swift_sources.code(path.read_text(encoding="utf-8"))
                if source.lstrip().startswith("#if DEBUG") or "/VeyrandiCLI/" in str(path):
                    continue
                findings += [f"{path.relative_to(root)}: it uses a required-reason API; declare {category} in "
                             f"{manifest} (AGENTS.md, Apple and data boundaries)."
                             for category, pattern in REASON_APIS.items()
                             if category not in declared and re.search(pattern, source)]
    return findings


@rule("motion-tokens")
def motion_tokens(root: Path) -> Finding:
    doc = text(root, "docs/design/spec/10-motion-and-feedback.md")
    code = text(root, "Sources/VeyrandiUI/Motion/Motion.swift")
    findings = []
    for token, seconds in re.findall(r"^\| (Fast|Short|Medium|Long|Reduced|Stagger) \| ([\d.]+) s", doc, re.MULTILINE):
        value = re.search(rf"static let {token.lower()} = Duration\.milliseconds\((\d+)\)", code)
        if not value or int(value.group(1)) != round(float(seconds) * 1000):
            findings.append(f"Motion.{token.lower()}: it differs from {seconds} s in docs/design/spec/10-motion-and-feedback.md.")
    pairs = (
        (r"^\| Settle curve \| cubic-bezier\(([^)]*)\)", r"static let settleCurve = MotionCurve\(([^)]*)\)"),
        (r"^\| Select curve \| spring, bounce ([\d.]+)", r"static let selectBounce = ([\d.]+)"),
        (r"^\| Menu start scale \| ([\d.]+)", r"static let menuFrom = ([\d.]+)"),
    )
    for stated, actual in pairs:
        left, right = re.search(stated, doc, re.MULTILINE), re.search(actual, code)
        if not left or not right or [float(v) for v in left.group(1).split(",")] != [float(v) for v in
                                                                                      right.group(1).split(",")]:
            findings.append(f"Motion.swift: {actual.split(' =')[0].split()[-1]} differs from the motion token table in "
                            "docs/design/spec/10-motion-and-feedback.md.")
    return findings


@rule("workflow-jobs")
def workflow_jobs(root: Path) -> Finding:
    files = workflows(root)
    ci = files.get(".github/workflows/ci.yml", "")
    findings = []
    jobs = workflow_job_blocks(ci)
    gate = jobs.get("gate", "")
    path = ".github/workflows/pull-request.yml"
    pull = files.get(path, "")
    checks = workflow_job_blocks(pull)
    if list(checks) != ["gate"] or "name: Merge gate" not in pull or re.search(r"^    if:", pull, re.MULTILINE):
        findings.append(f"{path}: keep one job, Merge gate, with no job condition (docs/ci.md).")
    if "head.repo.full_name != github.repository" not in pull:
        findings.append(f"{path}: the gate must fail for a fork pull request (docs/ci.md).")
    if "pull_request.draft" in pull:
        findings.append(f"{path}: the gate must also validate draft pull requests (docs/ci.md).")
    if "  pull_request:" in ci:
        findings.append(".github/workflows/ci.yml: start no Apple job for a pull request (docs/ci.md).")
    for part in ("name: Merge gate", "always()", "toJSON(needs)"):
        if ci and part not in gate:
            findings.append(f".github/workflows/ci.yml: the gate job must report each push to main with {part} "
                            "(docs/ci.md).")
    lfs = tomllib.loads(text(root, ".mise.toml") or "").get("tools", {}).get("git-lfs")
    for version in re.findall(r'git-lfs = "([^"]+)"', ci):
        if version != lfs:
            findings.append(f".github/workflows/ci.yml: git-lfs {version} differs from .mise.toml {lfs} (docs/ci.md).")
    for path, body in files.items():
        for name, job in workflow_job_blocks(body).items():
            for step in re.split(r"\n\s+- (?=name:|uses:|run:)", job):
                if "actions/checkout@" in step:
                    if path == ".github/workflows/pull-request.yml":
                        if "lfs: true" not in step:
                            findings.append(f"{path}: hydrate graphics for {name} (docs/ci.md).")
                    elif path != ".github/workflows/ci.yml" or name in {"route", "analysis-plan", "finalize"}:
                        if "lfs:" in step:
                            findings.append(f"{path}: omit LFS from {name} (docs/ci.md).")
                    elif name == "portable":
                        if "lfs: ${{ needs.route.outputs.scope == 'full' }}" not in step:
                            findings.append(f"{path}: hydrate LFS for the full portable check (docs/ci.md).")
                    elif "lfs: true" not in step:
                        findings.append(f"{path}: hydrate graphics for {name} (docs/ci.md).")
                if re.search(r"ci-ios\.py (?:cleanup-device|retain-\w+)|retain-ios-results", step) and "if: always()" not in step:
                    findings.append(f"{path}: give the cleanup or diagnostics step if: always() (docs/ci.md).")
        if "BUILD_GATE_HELD" in body or "build-gate" in body:
            findings.append(f"{path}: a workflow never uses build-gate or sets BUILD_GATE_HELD (docs/ci.md).")
    return findings


@rule("app-packages")
def app_packages(root: Path) -> Finding:
    project = text(root, "project.yml")
    findings = []
    for target in ("Veyrandi", "VeyrandiMac"):
        block = re.search(rf"^  {target}:\n(.*?)(?=^  \S|^\S|\Z)", project.split("\ntargets:\n", 1)[-1],
                          re.MULTILINE | re.DOTALL)
        packages = set(re.findall(r"- package: (\w+)", block.group(1) if block else ""))
        if packages - {"Veyrandi"}:
            findings.append(f"project.yml: {target} links {sorted(packages - {'Veyrandi'})}; the app links only the "
                            "local Veyrandi package (docs/ci.md).")
    return findings


@rule("catalog-russian")
def catalog_russian(root: Path) -> Finding:
    findings = []
    for path in sorted(p for folder in ("App", "Mac", "Share", "Sources", "Widgets") for p in (root / folder).rglob("*.xcstrings")):
        for key, entry in json.loads(path.read_text(encoding="utf-8")).get("strings", {}).items():
            entry = entry or {}
            localizations = entry.get("localizations", {})
            english, russian = localizations.get("en", {}), localizations.get("ru")
            if entry.get("shouldTranslate") is False:
                continue
            if russian is None or ("plural" in json.dumps(english) and "plural" not in json.dumps(russian)):
                findings.append(f"{path.relative_to(root)}: {key!r} has no Russian value with its plural forms "
                                "(docs/design/spec/11-iphone-ipad-accessibility-and-localization.md).")
    return findings


@rule("lumen-names")
def lumen_names(root: Path) -> Finding:
    code = " ".join(p.stem + " " + p.read_text(encoding="utf-8") for folder in ("Sources/VeyrandiPresentation", "Sources/VeyrandiUI", "Tests")
                    for p in (root / folder).rglob("*.swift"))
    known = set(re.findall(r"\w+", code))
    names = set()
    for path in ("DESIGN.md", "docs/design/overview-visual-foundation.md"):
        names |= {name.removesuffix(".swift") for name in re.findall(r"`([Ll]umen\w+(?:\.swift)?)", text(root, path))}
    return [f"docs/design/overview-visual-foundation.md: {name} names no type, member, or file. Fix the name."
            for name in sorted(names - known)]


@rule("rules-table")
def rules_table(root: Path) -> Finding:
    table = text(root, "docs/rules.md")
    listed = set(re.findall(r"^\| `([a-z0-9_-]+)` \|", table, re.MULTILINE))
    custom = set(re.findall(r"^  (native_\w+):\n", text(root, ".swiftlint.yml"), re.MULTILINE))
    known = set(swift_rules.RULES) | set(RULES) | custom
    findings = [f"docs/rules.md: add a row for the check {name}." for name in sorted(known - listed)]
    findings += [f"docs/rules.md: {name} is not a check in tools/swift_rules.py, .swiftlint.yml or "
                 "tools/tests/test_repository_rules.py. Remove the row." for name in sorted(listed - known)]
    for name, home in re.findall(r"^\| `([a-z0-9-]+)` \| [^|]+ \| \[[^\]]+\]\(([^)#]+)", table, re.MULTILINE):
        document = (root / "docs" / home).resolve()
        if document.name != "rules.md" and f"`{name}`" not in (document.read_text(encoding="utf-8")
                                                               if document.exists() else ""):
            findings.append(f"docs/rules.md: the home of {name} does not name its check. Link it from {home}.")
    samples = text(root, "tools/tests/test_code_quality.py")
    findings += [f"tools/tests/test_code_quality.py: add a sample for {name}." for name in sorted(custom)
                 if f'"{name}"' not in samples]
    return findings


class RepositoryRuleTests(unittest.TestCase):
    def test_share_manifest_covers_shared_files_and_package_dependencies(self):
        paths = ["Sources/VeyrandiApplication/Shared.swift", "Sources/VeyrandiPersistence/Store/NativeCaptureEntryFiles.swift"]
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for name in paths:
                path = root / name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text("let defaults = UserDefaults.standard")
            findings = privacy_reasons(root)
            for name in paths:
                self.assertTrue(any(name in line and "Share/PrivacyInfo.xcprivacy" in line for line in findings))

    def test_document_links(self):
        self.assertEqual(doc_links(ROOT), [])

    def test_this_repository_passes_each_rule(self):
        for name, check in RULES.items():
            if name == "doc-links":
                continue
            with self.subTest(rule=name):
                self.assertEqual(check(ROOT), [], name)


def tree(files: dict[str, str], links: dict[str, str] | None = None) -> Path:
    root = Path(tempfile.mkdtemp())
    for path, body in files.items():
        (root / path).parent.mkdir(parents=True, exist_ok=True)
        (root / path).write_text(body, encoding="utf-8")
    for path, target in (links or {}).items():
        (root / path).parent.mkdir(parents=True, exist_ok=True)
        (root / path).symlink_to(target)
    return root


WARNING = "> [!WARNING]\n> In development.\n\nText\n"
GOOD_PROJECT = ('name: V\noptions:\n  deploymentTarget:\n    iOS: "26.0"\ntargets:\n  M:\n    type: app\n'
                '    platform: macOS\n    deploymentTarget: "26.0"\n    sources:\n      - path: UITests\n'
                '        excludes: [.swiftlint.yml]\npackages:\n  A:\n    exactVersion: 1.0.0\n')
GOOD_PACKAGE = ('platforms: [.iOS(.v26), .macOS(.v26)],\n    targets: [\n'
                '        .target(name: "VeyrandiCore", swiftSettings: s),\n'
                '        .target(name: "VeyrandiApplication", dependencies: ["VeyrandiCore"], swiftSettings: s),\n'
                '        .testTarget(name: "VeyrandiCoreTests", dependencies: ["VeyrandiCore", "VeyrandiApplication"]),\n'
                '    ],\n')
GOOD_PULL_REQUEST = ("on:\n  pull_request:\npermissions:\n  contents: read\njobs:\n  gate:\n    name: Merge gate\n"
                     "    runs-on: ubuntu-latest\n    steps:\n      - name: Refuse a fork\n"
                     "        if: ${{ github.event.pull_request.head.repo.full_name != github.repository }}\n        run: exit 1\n")
GOOD_WORKFLOW = ("on:\n  push:\npermissions:\n  contents: read\njobs:\n  route:\n"
                 "    runs-on: ubuntu-latest\n    steps:\n"
                 "      - uses: actions/checkout@" + "a" * 40 + " # v1.0.0\n        with:\n          persist-credentials: false\n"
                 "  gate:\n    name: Merge gate\n    needs: [route]\n    if: ${{ always() }}\n"
                 "    runs-on: ubuntu-latest\n    steps:\n      - env:\n          RESULTS: ${{ toJSON(needs) }}\n"
                 "        run: jq -e . <<< \"$RESULTS\"\n")
GOOD_CI_DOC = "| Action | Release | Full commit |\n| --- | --- | --- |\n| `actions/checkout` | v1.0.0 | `" + "a" * 40 + "` |\n"
GOOD = {
    "README.md": WARNING, "AGENTS.md": WARNING + "The deployment targets are iOS 26.0 and macOS 26.0.\n",
    "CLAUDE.md": WARNING, "project.yml": GOOD_PROJECT, "Package.swift": GOOD_PACKAGE,
    ".github/workflows/ci.yml": GOOD_WORKFLOW, "docs/ci.md": GOOD_CI_DOC,
    ".github/workflows/pull-request.yml": GOOD_PULL_REQUEST,
    ".github/dependabot.yml": ("updates:\n  - package-ecosystem: npm\n    cooldown:\n      default-days: 7\n"
                               "  - package-ecosystem: github-actions\n    cooldown:\n      default-days: 7\n"),
    ".github/renovate.json": '{"automerge": false, "minimumReleaseAge": "7 days"}',
    "package.json": '{"engines": {"node": ">=26.13.1 <27"}, "devDependencies": {"a": "1.2.3"}}',
    ".mise.toml": '[tools]\nxcodegen = "2.49.0"\nswiftlint = "0.65.1"\nnode = "26.13.1"\n',
    "tools/check.sh": "test \"$(xcodegen --version)\" = 'Version: 2.49.0'\ntest \"$(node --version)\" = 'v26.13.1'\n",
    "tools/lint.sh": "test \"$(swiftlint version)\" = '0.65.1'\n", "tools/analyze.sh": "= '0.65.1'\n",
    "tools/test-ios.sh": "axe --agent describe-ui\nxcodebuild CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= test\n",
    "tools/ci-ios.py": "run(['xcodebuild', 'CODE_SIGN_IDENTITY=-', 'DEVELOPMENT_TEAM='])\n",
    ".swiftlint.yml": "analyzer_rules:\n  - unused_import\ncustom_rules:\n  native_shadow:\n    name: S\n",
    "docs/architecture/module-contracts.md": "```mermaid\nflowchart TD\n    Application --> Core\n```\n",
    "Sources/VeyrandiIntegrations/Sync/CloudKitSyncTransport.swift": 'containerIdentifier = "iCloud.dev.a"\n',
    "App/Veyrandi.entitlements": "<string>iCloud.dev.a</string>", "Mac/VeyrandiMac.entitlements": "<string>iCloud.dev.a</string>",
    **{f"Sources/VeyrandiPresentation/Resources/Fonts/Allo-{face}.otf": "" for face in ("Regular", "Medium", "SemiBold", "Bold")},
    "Sources/VeyrandiPresentation/Resources/Fonts/OFL.txt": "",
    "docs/design/spec/16-widgets.md": "| Widget | Families |\n| --- | --- |\n| Net worth | small, medium |\n",
    "Widgets/NetWorthWidget.swift": ".supportedFamilies([.systemSmall, .systemMedium])\n",
    "DESIGN.md": "[log](docs/design/decision-log.md)\n", "docs/design/decision-log.md": "## 2026-11-28\n",
    "docs/features/README.md": "catalog: 1 features.\n| F-001 | [A](a/f-001.md) | x |\n", "docs/features/a/f-001.md": "",
    "docs/journeys/README.md": "journeys: 1 paths.\n| J-001 | [A](a/j-001.md) | x |\n", "docs/journeys/a/j-001.md": "",
    "docs/product-decisions.md": "All 1 features and 1 journeys remain Planned.\n",
    "App/PrivacyInfo.xcprivacy": "NSPrivacyAccessedAPICategoryUserDefaults", "App/A.swift": "let d = UserDefaults.standard\n",
    "docs/design/spec/10-motion-and-feedback.md": ("| Fast | 0.12 s | x |\n| Settle curve | cubic-bezier(0.22, 0.61, 0.36, 1) |\n"
                                                   "| Select curve | spring, bounce 0.1 over Medium |\n| Menu start scale | 0.92 |\n"),
    "Sources/VeyrandiUI/Motion/Motion.swift": ("static let fast = Duration.milliseconds(120)\n"
                                               "static let settleCurve = MotionCurve(0.22, 0.61, 0.36, 1)\n"
                                               "static let selectBounce = 0.1\nstatic let menuFrom = 0.92\n"),
    "tools/tests/test_code_quality.py": '"native_shadow": [...]\n',
    "UITests/A.swift": "import XCTest\n",
    "Sources/VeyrandiUI/Resources/Localizable.xcstrings": ('{"strings": {"Saved": {"localizations": {"en": {}, "ru": {}}},'
                                                          ' "%lld": {"shouldTranslate": false}}}'),
    "Sources/VeyrandiUI/DesignSystem/LumenSurface.swift": "struct LumenCard {}\n",
    "docs/design/overview-visual-foundation.md": "`LumenCard` in `LumenSurface.swift`.\n",
}
GOOD_LINKS = {"UITests/.swiftlint.yml": "../config/swiftlint-tests.yml"}
BAD: dict[str, dict[str, str]] = {
    "dev-warning": {"CLAUDE.md": "> [!WARNING]\n> Old text.\n"},
    "deployment-target": {"Package.swift": GOOD_PACKAGE.replace(".iOS(.v26)", ".iOS(.v27)")},
    "signing-local": {"project.yml": GOOD_PROJECT + "    DEVELOPMENT_TEAM: ABCDE12345\n"},
    "test-lint-config": {"project.yml": GOOD_PROJECT.replace("      - path: UITests\n        excludes: [.swiftlint.yml]\n",
                                                             "      - UITests\n")},
    "workflow-runner": {".github/workflows/ci.yml": GOOD_WORKFLOW.replace("ubuntu-latest",
                                                                          "macos-latest")},
    "workflow-permissions": {".github/workflows/ci.yml": GOOD_WORKFLOW.replace("contents: read", "contents: write")},
    "workflow-triggers": {".github/workflows/ci.yml": GOOD_WORKFLOW.replace("  push:\n", "  push:\n    paths: [App/**]\n")},
    "action-pins": {".github/workflows/ci.yml": GOOD_WORKFLOW.replace("a" * 40, "v1")},
    "dependency-updates": {".github/renovate.json": '{"automerge": true, "minimumReleaseAge": "7 days"}'},
    "exact-versions": {"package.json": '{"engines": {"node": ">=26.13.1 <27"}, "devDependencies": {"a": "^1.2.3"}}'},
    "tool-versions": {".mise.toml": '[tools]\nxcodegen = "2.50.0"\nswiftlint = "0.65.1"\nnode = "26.13.1"\n'},
    "swiftlint-analyzer": {".swiftlint.yml": "analyzer_rules:\n  - unused_import\n  - unused_declaration\n"
                                             "custom_rules:\n  native_shadow:\n    name: S\n"},
    "module-graph": {"docs/architecture/module-contracts.md": "```mermaid\nflowchart TD\n    Core --> Application\n```\n"},
    "package-tests": {"Package.swift": GOOD_PACKAGE.replace('"VeyrandiCore", "VeyrandiApplication"]', '"VeyrandiCore"]')},
    "gate-scripts": {"tools/test-ios.sh": "axe describe-ui\n./tools/test-storekit.sh\n"},
    "workflow-jobs": {".github/workflows/ci.yml": GOOD_WORKFLOW + "      - run: build-gate -- ls\n"},
    "app-packages": {"project.yml": GOOD_PROJECT.replace("targets:\n  M:", "targets:\n  Veyrandi:\n    dependencies:\n"
                                                         "      - package: SnapshotTesting\n  M:")},
    "no-html-design": {"docs/design/mockup.html": "<html></html>"},
    "cloudkit-container": {"Mac/VeyrandiMac.entitlements": "<string>iCloud.dev.b</string>"},
    "bundled-fonts": {"Sources/VeyrandiPresentation/Resources/Fonts/Inter.ttf": ""},
    "app-icon-set": {"project.yml": GOOD_PROJECT + "    ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES: B\n"},
    "widget-families": {"Widgets/NetWorthWidget.swift": ".supportedFamilies([.systemSmall])\n"},
    "catalog-count": {"docs/product-decisions.md": "All 2 features and 1 journeys remain Planned.\n"},
    "doc-links": {"DESIGN.md": "[spec](docs/design/spec/99-missing.md)\n"},
    "privacy-reasons": {"App/B.swift": "let d = url.resourceValues(forKeys: [.creationDateKey]).creationDate\n"},
    "motion-tokens": {"Sources/VeyrandiUI/Motion/Motion.swift": "static let fast = Duration.milliseconds(150)\n"
                                                                "static let settleCurve = MotionCurve(0.22, 0.61, 0.36, 1)\n"
                                                                "static let selectBounce = 0.1\nstatic let menuFrom = 0.92\n"},
    "catalog-russian": {"Sources/VeyrandiUI/Resources/Localizable.xcstrings":
                        '{"strings": {"Saved": {"localizations": {"en": {"stringUnit": {"value": "Saved"}}}}}}'},
    "lumen-names": {"docs/design/overview-visual-foundation.md": "Use `LumenGone` for the card.\n"},
    "rules-table": {"docs/rules.md": "| `native_shadow` | x |\n| `gone-rule` | x |\n"
                                     "| `dev-warning` | Warning | [AGENTS](../AGENTS.md) | hard |\n"},
}


class RuleSampleTests(unittest.TestCase):
    def test_each_rule_is_quiet_on_the_good_sample(self):
        root = tree(GOOD, GOOD_LINKS)
        for name, check in RULES.items():
            if name == "rules-table":
                continue
            with self.subTest(rule=name):
                self.assertEqual(check(root), [], name)

    def test_each_rule_fires_on_its_bad_sample(self):
        self.assertEqual(set(BAD), set(RULES))
        for name, change in BAD.items():
            with self.subTest(rule=name):
                self.assertTrue(RULES[name](tree({**GOOD, **change}, GOOD_LINKS)), name)

    def test_module_graph_tracks_multiline_package_products(self):
        product = '.product(\n    name: "MCP",\n    package: "swift-sdk"\n)'
        package = GOOD_PACKAGE.replace('dependencies: ["VeyrandiCore"]', f'dependencies: ["VeyrandiCore", {product}]')
        diagram = "docs/architecture/module-contracts.md"
        files = {**GOOD, "Package.swift": package}
        self.assertIn("Application --> ExternalMCP", str(module_graph(tree(files))))
        files[diagram] = GOOD[diagram].replace("flowchart TD", "flowchart TD\n    Application --> ExternalMCP[Swift SDK]")
        self.assertEqual(module_graph(tree(files)), [])

    def test_a_missing_test_lint_link_fires(self):
        self.assertTrue(test_lint_config(tree(GOOD)))

    def test_the_rules_table_finds_each_kind_of_drift(self):
        listed = "".join(f"| `{name}` | x |\n" for name in [*swift_rules.RULES, *RULES, "native_shadow"])
        extra = rules_table(tree({**GOOD, "docs/rules.md": listed + "| `gone-rule` | x |\n"}))
        self.assertEqual(extra, ["docs/rules.md: gone-rule is not a check in tools/swift_rules.py, .swiftlint.yml or "
                                 "tools/tests/test_repository_rules.py. Remove the row."])
        home = rules_table(tree({**GOOD, "docs/rules.md": listed.replace(
            "| `dev-warning` | x |", "| `dev-warning` | Warning | [AGENTS](../AGENTS.md) |")}))
        self.assertEqual(home, ["docs/rules.md: the home of dev-warning does not name its check. Link it from ../AGENTS.md."])
        missing = rules_table(tree({**GOOD, "docs/rules.md": listed.replace("| `dev-warning` | x |\n", "")}))
        self.assertEqual(missing, ["docs/rules.md: add a row for the check dev-warning."])
        unsampled = rules_table(tree({**GOOD, "docs/rules.md": listed, "tools/tests/test_code_quality.py": ""}))
        self.assertEqual(unsampled, ["tools/tests/test_code_quality.py: add a sample for native_shadow."])

    def test_another_string_switch_in_the_icon_file_names_no_alternate_icon(self):
        project = GOOD_PROJECT.replace("targets:\n  M:\n    type: app\n", "targets:\n  Veyrandi:\n    type: app\n"
                                       "    ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES: B\n")
        icon = ("enum NativeAppIcon {\n    case a\n    case b\n\n    var alternateName: String? {\n        switch self {\n"
                '        case .a: nil\n        case .b: "B"\n        }\n    }\n\n    var previewName: String {\n'
                '        switch self {\n        case .a: "PreviewA"\n        case .b: "PreviewB"\n        }\n    }\n}\n')
        files = {**GOOD, "project.yml": project, "App/B.icon/icon.json": "{}",
                 "Sources/VeyrandiUI/Preferences/NativeAppIcon.swift": icon}
        self.assertEqual(app_icon_set(tree(files, GOOD_LINKS)), [])
        files["Sources/VeyrandiUI/Preferences/NativeAppIcon.swift"] = icon.replace('.b: "B"', '.b: "C"')
        self.assertTrue(app_icon_set(tree(files, GOOD_LINKS)))

    def test_widget_families_check_both_platforms(self):
        spec = "| Net worth | small, medium; inline |\n"
        source = ("#if os(macOS)\n.supportedFamilies([.systemSmall, .systemMedium])\n#else\n"
                  ".supportedFamilies([.systemSmall, .systemMedium, .accessoryInline])\n#endif")
        for sample, valid in ((source, True), (source.replace(", .systemMedium", "", 1), False),
                              (source.replace(", .accessoryInline", ""), False),
                              (source.replace(".systemSmall", ".accessoryInline", 1), False)):
            files = {**GOOD, "docs/design/spec/16-widgets.md": spec, "Widgets/NetWorthWidget.swift": sample}
            self.assertEqual(not widget_families(tree(files)), valid, sample)

    def test_an_unknown_widget_family_is_a_finding(self):
        findings = widget_families(tree({**GOOD, "docs/design/spec/16-widgets.md": "| Net worth | small, huge |\n"}))
        self.assertEqual(findings, ["docs/design/spec/16-widgets.md: Net worth names an unknown family huge."])

    def test_the_rules_table_lists_every_check_once(self):
        listed = "".join(f"| `{name}` | x |\n" for name in [*swift_rules.RULES, *RULES, "native_shadow"])
        self.assertEqual(rules_table(tree({**GOOD, "docs/rules.md": listed})), [])


if __name__ == "__main__":
    unittest.main()
