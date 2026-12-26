#!/usr/bin/env python3
"""Check the module import policy and ratchet unsafe patterns in Swift code.

config/module-imports.json names the modules that each Sources module can import
(docs/architecture/module-contracts.md). tools/swift-rules-baseline.json records how
often each ratcheted pattern occurs in each area; a count can go down, never up.
The checks read code and tool directives: other comments and string literals do not count.
"""

from __future__ import annotations

import argparse
import fnmatch
import functools
import json
import re
import sys
from collections import Counter, defaultdict
from collections.abc import Callable, Iterator
from dataclasses import dataclass

import swift_comments
from swift_sources import IMPORT, SCOPE, TESTS, both_sources, sources

ROOT = swift_comments.ROOT
POLICY = ROOT / "config" / "module-imports.json"
BASELINE = ROOT / "tools" / "swift-rules-baseline.json"
UI = ("App", "Mac", "Share", "Sources/VeyrandiPresentation", "Sources/VeyrandiUI", "Widgets")
DESIGN_SYSTEM = ("Sources/VeyrandiPresentation", "Sources/VeyrandiUI/DesignSystem")
CLOCK_OWNERS = (
    "Sources/VeyrandiCLI/VeyrandiCLIClock.swift",
    "Sources/VeyrandiPresentation",
    "Sources/VeyrandiUI/DesignSystem",
    "Sources/VeyrandiUI/Shaders",
    "Sources/VeyrandiUI/ThinkingOrbs",
    "Sources/VeyrandiUI/Capture/NativeCaptureVoiceInput.swift",
    "Sources/VeyrandiUI/Chrome/NativeUnitSwitch.swift",
    "Sources/VeyrandiUI/Shell/LumenUnitPhase.swift",
)
PRIVATE_DECLARATION = re.compile(
    r"(?<!\w)(?:private|fileprivate)\s+"
    r"(?:(?:static|class|final|override|lazy|nonisolated|mutating|dynamic|weak|unowned|indirect)\s+)*"
    r"(func|var|let|struct|class|enum|actor|protocol|typealias)\s+`?(\w+)"
)
REGISTERING_WRAPPER = re.compile(r"@(?:UI|NS|WK)ApplicationDelegateAdaptor\b")
PROPERTY_WRAPPER = re.compile(
    r"@(?:Environment|EnvironmentObject|State|StateObject|ObservedObject|Binding|Bindable|AppStorage|SceneStorage"
    r"|FocusState|AccessibilityFocusState|GestureState|Namespace|ScaledMetric|FetchRequest|Query)\b"
)
COMPUTED = re.compile(r"\s*:[^=\n]*\{\s*$")
IDENTIFIER = re.compile(r"(?<!\w)[_$]?(\w+)")
DECLARATION_KEYWORD = re.compile(r"\b(?:func|var|let|struct|class|enum|actor|protocol|typealias|case|init)\b")
MONEY_WORDS = {"amount", "amounts", "balance", "balances", "price", "prices", "total", "totals", "cost", "costs",
               "fee", "fees", "spent", "remaining", "money"}
MONEY_DECLARATION = re.compile(r"\b(\w+)\s*:\s*\[?\s*(?:Double|Float|CGFloat)\b")


def attribute_start(text: str, line_start: int) -> int:
    start = line_start
    while start > 0:
        previous = text.rfind("\n", 0, start - 1) + 1
        line = text[previous : start - 1]
        if not line.lstrip().startswith("@") or DECLARATION_KEYWORD.search(line):
            break
        start = previous
    return start


def unused_private(text: str) -> Iterator[re.Match[str]]:
    declarations = list(PRIVATE_DECLARATION.finditer(text))
    if not declarations:
        return
    names = Counter(IDENTIFIER.findall(text))
    for match in declarations:
        kind, name = match.group(1), match.group(2).removeprefix("_")
        line_start = text.rfind("\n", 0, match.start()) + 1
        line_end = text.find("\n", match.end())
        line_end = len(text) if line_end < 0 else line_end
        start = attribute_start(text, line_start)
        attached = text[start : match.start()]
        if name == "CodingKeys" or REGISTERING_WRAPPER.search(attached):
            continue
        if kind in ("var", "let") and not PROPERTY_WRAPPER.search(attached) \
                and not COMPUTED.match(text, match.end(), line_end):
            continue
        if names[name] == Counter(IDENTIFIER.findall(text[start:line_end]))[name]:
            yield match


def money_double(text: str) -> Iterator[re.Match[str]]:
    for match in MONEY_DECLARATION.finditer(text):
        words = re.findall(r"[a-z]+|[A-Z][a-z]*", match.group(1))
        if words and words[-1].lower() in MONEY_WORDS:
            yield match


AVAILABILITY = re.compile(r"(?:#available|#unavailable|@available)\s*\(([^()\n]*)\)")
PLATFORM_VERSION = re.compile(r"\b(iOS|macOS)\s+(\d+(?:\.\d+)*)")
PACKAGE_PLATFORM = re.compile(r"\.(iOS|macOS)\(\s*\.v(\d+)(?:_(\d+))?\s*\)")


def deployment_floors(manifest: str) -> dict[str, tuple[int, ...]]:
    return {name: (int(major), int(minor or 0)) for name, major, minor in PACKAGE_PLATFORM.findall(manifest)}


def version(text: str) -> tuple[int, ...]:
    parts = tuple(int(part) for part in text.split("."))
    return parts + (0,) * (2 - len(parts))


@functools.cache
def package_floors() -> dict[str, tuple[int, ...]]:
    return deployment_floors((ROOT / "Package.swift").read_text(encoding="utf-8"))


def obsolete_availability(text: str, floors: dict[str, tuple[int, ...]] | None = None) -> Iterator[re.Match[str]]:
    floors = floors if floors is not None else package_floors()
    for match in AVAILABILITY.finditer(text):
        if any(name in floors and version(number) <= floors[name]
               for name, number in PLATFORM_VERSION.findall(match.group(1))):
            yield match


KEYCHAIN_WRITE = re.compile(r"\bSecItem(?:Add|Update)\s*\(")
OBSERVABLE = re.compile(r"@Observable\b")


def closing(text: str, start: int) -> int:
    """Return the end of the bracket that is open at start."""
    depth, end = 1, start
    while depth and end < len(text):
        depth += {"(": 1, "{": 1, ")": -1, "}": -1}.get(text[end], 0)
        end += 1
    return end


def configuration_without_local_store(text: str) -> Iterator[re.Match[str]]:
    for match in re.finditer(r"\bModelConfiguration\s*\(", text):
        if not re.search(r"\bcloudKitDatabase\s*:\s*\.none\b", text[match.end() : closing(text, match.end())]):
            yield match


def keychain_scope(text: str) -> Iterator[re.Match[str]]:
    if re.search(r"\bkSecAttrSynchronizable\b(?:\s+as\s+String)?\s*\]?\s*[:=]\s*(?:false|kCFBooleanFalse)\b", text) \
            and re.search(r"\bkSecAttrAccessible\w*ThisDeviceOnly\b", text):
        return
    yield from KEYCHAIN_WRITE.finditer(text)


SPACING_VALUE = re.compile(r"(?:\.padding\(\s*(?:\.[A-Za-z]+\s*,\s*)?|\bspacing\s*:\s*)(\d+(?:\.\d+)?)\b(?!\s*[*/+-])")
SCALE_FACTOR = re.compile(r"\.minimumScaleFactor\(\s*(\d*\.?\d+)\s*\)")
TEXT_FIELD = re.compile(r"\b(?:TextField|SecureField)\s*\(")
FIELD_PROMPT = re.compile(r"\bprompt\s*:\s*")
FIELD_LABEL = re.compile(r"\s*\{")
EMPTY_TEXT = re.compile(r"Text\(verbatim: {3}\)")  # The code view blanks a string: one space, then the two quotes of "".
FILE_START = re.compile(r"\A\s*")


def off_spacing_scale(text: str) -> Iterator[re.Match[str]]:
    for match in SPACING_VALUE.finditer(text):
        value = float(match.group(1))
        if match.group(0).startswith(".padding") and value.is_integer() and 1 <= value <= 15:
            continue
        if not (value.is_integer() and int(value) % 4 == 0 and value <= 32):
            yield match


def placeholder_without_ink(text: str) -> Iterator[re.Match[str]]:
    """Judge the text that the system draws: the prompt, else the label, else the title."""
    for match in TEXT_FIELD.finditer(text):
        end = closing(text, match.end())
        prompt = FIELD_PROMPT.search(text, match.end(), end)
        label = FIELD_LABEL.match(text, end)
        if prompt:
            drawn = text[prompt.end() : end]
        elif label:
            drawn = text[label.end() : closing(text, label.end())]
        else:
            yield match
            continue
        if re.search(r"\bText\b", drawn) and "Lumen.secondaryInk" not in drawn and not EMPTY_TEXT.match(drawn):
            yield match


def small_scale_factor(text: str) -> Iterator[re.Match[str]]:
    for match in SCALE_FACTOR.finditer(text):
        if float(match.group(1)) < 0.7:
            yield match


def outside_debug(text: str) -> Iterator[re.Match[str]]:
    body = text.strip()
    if not re.match(r"#if DEBUG\b", body) or not body.endswith("#endif"):
        yield FILE_START.match(text)


def widget_without_entry(text: str) -> Iterator[re.Match[str]]:
    if "widgetURL" not in text or "accessibilityElement(children:" not in text:
        yield FILE_START.match(text)


def pasteboard_without_limits(text: str) -> Iterator[re.Match[str]]:
    for match in re.finditer(r"\bUIPasteboard\s*\.\s*general\s*\.\s*(?:set\w*\s*\(|(?:string|strings|url|urls|image|images|items)"
                             r"\s*=(?!=))", text):
        statement = text[match.end() : match.end() + 400]
        if "localOnly" not in statement or "expirationDate" not in statement:
            yield match


CORE_TYPE = re.compile(r"^[ \t]*(?:@\w+\s+)*public\s+(?:(?:final|indirect)\s+)?(?:struct|enum|class)\s+(\w+)[^{\n]*",
                       re.MULTILINE)


def core_without_sendable(text: str) -> Iterator[re.Match[str]]:
    for match in CORE_TYPE.finditer(text):
        if not re.search(r"\bSendable\b", match.group(0)) and not re.search(
                rf"\bextension\s+{match.group(1)}\s*:[^{{\n]*\bSendable\b", text):
            yield match


def live_test_outside_flag(text: str) -> Iterator[re.Match[str]]:
    flag = text.find("#if VEYRANDI_LIVE_AI")
    for match in re.finditer(r"@(?:Test|Suite)\b|\b(?:struct|class|func)\s+\w", text):
        if flag < 0 or match.start() < flag:
            yield match
            return


def observable_off_main_actor(text: str) -> Iterator[re.Match[str]]:
    for match in OBSERVABLE.finditer(text):
        line_start = text.rfind("\n", 0, match.start()) + 1
        declaration = re.compile(r"\b(?:class|final|struct|actor)\b").search(text, match.end())
        end = text.find("\n", declaration.end()) if declaration else -1
        block = text[attribute_start(text, line_start) : len(text) if end < 0 else end]
        if "@MainActor" not in block:
            yield match


@dataclass(frozen=True)
class Rule:
    pattern: re.Pattern[str] | None
    advice: str
    paths: tuple[str, ...] = SCOPE
    find: Callable[[str], Iterator[re.Match[str]]] | None = None
    exclude: tuple[str, ...] = ()
    names: tuple[str, ...] = ()
    strings: bool = False
    hard: bool = False
    permitted: tuple[tuple[str, re.Pattern[str]], ...] = ()
    folders: bool = False

    def applies(self, path: str) -> bool:
        def under(prefixes: tuple[str, ...]) -> bool:
            return any(path == prefix or path.startswith(prefix + "/") for prefix in prefixes)
        named = not self.names or any(fnmatch.fnmatch(path.rsplit("/", 1)[-1], name) for name in self.names)
        return named and under(self.paths) and not under(self.exclude)

    def matches(self, text: str) -> Iterator[re.Match[str]]:
        return self.find(text) if self.find else self.pattern.finditer(text)

    def permits(self, path: str, match: re.Match[str]) -> bool:
        return any(path == file and allowed.fullmatch(match.group(0)) for file, allowed in self.permitted)


RULES: dict[str, Rule] = {
    "task-detached": Rule(
        re.compile(r"\bTask\s*(?:<[^>\n]*>)?\s*\.\s*detached\b|(?<![\w.])\.detached\s*[({]"),
        "Use structured work or an @concurrent function (docs/architecture/module-contracts.md).",
    ),
    "unchecked-sendable": Rule(
        re.compile(r"@unchecked\s+(?:@\w+\s+)*(?:Swift\s*\.\s*)?Sendable\b"),
        "Use an actor, a Mutex, or a Sendable value.",
    ),
    "nonisolated-unsafe": Rule(
        re.compile(r"\bnonisolated\s*\(\s*unsafe\s*\)"),
        "Use an actor, a Mutex, or a Sendable value.",
    ),
    "try-optional": Rule(
        re.compile(r"\btry\?(?!\s*(?:await\s+)?Task\.sleep\b)"),
        "Handle or throw the error; try? discards it. try? Task.sleep does not count.",
    ),
    "decimal-to-double": Rule(
        re.compile(
            r"\.(?:double|float)Value\b|\b(?:Double|Float|CGFloat)\s*\(\s*truncating:"
            r"|\b(?:Double|Float|CGFloat)\s*\([^()\n]*canonicalString"
        ),
        "Keep amounts exact; for chart geometry use ExactDecimal.doubleApproximation (docs/numerical-contracts.md).",
    ),
    "money-double": Rule(
        None,
        "Store an amount as Money or ExactDecimal, never as binary floating point (docs/numerical-contracts.md).",
        tuple(f"Sources/Veyrandi{name}" for name in ("Core", "Application", "Persistence", "Integrations", "CLI")),
        money_double,
    ),
    "unused-private": Rule(
        None,
        "Delete the declaration: no code in its file uses this private or fileprivate name.",
        find=unused_private,
    ),
    "ui-storage": Rule(
        re.compile(r"\bUserDefaults\b|@AppStorage\b"),
        "Read and write device preferences through NativeDevicePreferenceStore (docs/architecture/module-contracts.md).",
        ("Sources/VeyrandiUI",),
        hard=True,
    ),
    "swiftlint-disable": Rule(
        re.compile(r"\bswiftlint:disable\b"),
        "Fix the code inside the budget (docs/code-quality.md, Size and complexity budgets).",
        SCOPE + TESTS,
    ),
    "data-migration": Rule(
        re.compile(r"\b(?:SchemaMigrationPlan|VersionedSchema|MigrationStage)\b"),
        "Change the unreleased schema directly; add no migration or legacy decoder (AGENTS.md, Apple and data "
        "boundaries).",
    ),
    "obsolete-availability": Rule(
        None,
        "Remove this platform from the gate, or the whole gate: the deployment target in Package.swift already has "
        "this API (AGENTS.md, Apple and data boundaries).",
        find=obsolete_availability,
    ),
    "network-outside-integrations": Rule(
        re.compile(r"\b(?:URLSession|NWConnection|NWListener|NWBrowser)\b"),
        "Move network access into Sources/VeyrandiIntegrations behind an Application interface "
        "(docs/architecture/execution-and-privacy.md).",
        exclude=("Sources/VeyrandiIntegrations",),
    ),
    "keychain-scope": Rule(
        None,
        "Set kSecAttrSynchronizable to false and a ThisDeviceOnly kSecAttrAccessible value on each item "
        "(docs/architecture/storage-and-sync.md).",
        find=keychain_scope,
    ),
    "swiftdata-cloud-sync": Rule(
        None,
        "Keep SwiftData stores local with cloudKitDatabase: .none; sync goes through the encrypted transport "
        "(docs/architecture/storage-and-sync.md).",
        find=configuration_without_local_store,
    ),
    "insecure-crypto": Rule(
        re.compile(r"\bimport\s+CommonCrypto\b|\bInsecure\s*\.|\bCC(?:_[A-Z0-9]+|[A-Z]\w*)\s*\(|\barc4random\w*\s*\("),
        "Use CryptoKit and SecRandomCopyBytes (docs/architecture/security-and-recovery.md).",
        permitted=(
            ("Sources/VeyrandiIntegrations/Sync/CryptoKitSyncCrypto.swift", re.compile(r"import\s+CommonCrypto")),
            (
                "Sources/VeyrandiIntegrations/Sync/CryptoKitSyncCrypto.swift",
                re.compile(r"(?:CCKeyDerivationPBKDF|CCPBKDFAlgorithm|CCPseudoRandomAlgorithm)\s*\("),
            ),
        ),
    ),
    "console-log": Rule(
        re.compile(r"(?:\bSwift\s*\.\s*|(?<![.\w]))(?:print|debugPrint|NSLog|dump)\s*\("),
        "Write no console output: it can carry user data (AGENTS.md, Apple and data boundaries). Only the CLI "
        "prints its result.",
        exclude=("Sources/VeyrandiCLI",),
    ),
    "log-public-value": Rule(
        re.compile(r"\bprivacy\s*:\s*\.public\b"),
        "Log no value as public: it can carry user data (AGENTS.md, Apple and data boundaries).",
    ),
    "test-api-in-production": Rule(
        re.compile(r"@testable\s+import\b|\b\w+ForTesting\b|\bforTesting\s*:"),
        "Keep test APIs out of production sources (docs/testing.md).",
    ),
    "xctest-in-unit-tests": Rule(
        re.compile(r"^[ \t]*(?:@\w+\s+)*(?:(?:public|internal|private)\s+)?import\s+XCTest\b", re.MULTILINE),
        "Write unit tests with Swift Testing (docs/testing.md).",
        ("Tests",),
    ),
    "swift-testing-in-ui-tests": Rule(
        re.compile(r"^[ \t]*(?:@\w+\s+)*(?:(?:public|internal|private)\s+)?import\s+Testing\b", re.MULTILINE),
        "Write app, UI and screenshot tests with XCTest (docs/testing.md).",
        ("UITests", "E2ETests", "SnapshotTests", "MacUITests"),
    ),
    "fixed-sleep": Rule(
        re.compile(r"\bThread\s*\.\s*sleep\b|(?<![.\w])u?sleep\s*\(|\bTask\s*\.\s*sleep\b"),
        "Wait for a condition with a deadline, not for a fixed time (docs/testing.md).",
        ("UITests", "E2ETests", "SnapshotTests", "MacUITests"),
    ),
    "static-shared": Rule(
        re.compile(r"\bstatic\s+(?:let|var)\s+shared\b"),
        "Pass the dependency in from the app composition; add no global instance "
        "(docs/architecture/module-contracts.md, Adapter and isolation rules).",
        ("Sources",),
    ),
    "observable-off-main-actor": Rule(
        None,
        "Mark the observable presentation model @MainActor (docs/architecture/execution-and-privacy.md).",
        ("Sources/VeyrandiUI", "App", "Mac", "Widgets", "Share"),
        observable_off_main_actor,
    ),
    "integrations-ledger-write": Rule(
        re.compile(r"\bLedgerRepository\b"),
        "Return a draft or a reviewable change; only Application commands write the ledger "
        "(docs/architecture/module-contracts.md).",
        ("Sources/VeyrandiIntegrations",),
    ),
    "model-container-owner": Rule(
        re.compile(r"\bModel(?:Container|Configuration)\s*\("),
        "Open SwiftData stores only in Sources/VeyrandiPersistence (docs/architecture/storage-and-sync.md).",
        exclude=("Sources/VeyrandiPersistence",),
    ),
    "dynamic-code": Rule(
        re.compile(r"\bimport\s+JavaScriptCore\b|\bdlopen\s*\(|\bNSClassFromString\s*\(|\bevaluateJavaScript\b"),
        "Bundle reviewed Swift source; configuration cannot load code (docs/architecture/integrations.md).",
    ),
    "xml-external-entities": Rule(
        re.compile(r"\bshouldResolveExternalEntities\s*=\s*true\b"),
        "Never resolve external XML entities (docs/adr/0025-import.md).",
    ),
    "audio-file-write": Rule(
        re.compile(r"\bAVAudioFile\s*\(\s*forWriting\b|\bAVAudioRecorder\b"),
        "Keep speech audio in memory; never store it (docs/adr/0012-capture.md).",
    ),
    "core-device-clock": Rule(
        re.compile(r"\b(?:Calendar|TimeZone|Locale)\s*\.\s*(?:current|autoupdatingCurrent)\b"),
        "Pass the calendar, time zone, and locale in; Core never reads the device settings "
        "(docs/business-models.md).",
        ("Sources/VeyrandiCore",),
    ),
    "real-clock": Rule(
        re.compile(
            r"\bDate\s*\(\s*\)|\bDate\s*\.\s*now\b|\bDate\s*\.\s*init\b(?!\s*\(\s*[^\s)])|\bDate\s*\.\s*timeIntervalSinceReferenceDate\b|(?<![\w)\].?!])\.now\b(?!\s*\()"
            r"|\btimeIntervalSinceNow\b|\bisDateIn(?:Today|Yesterday|Tomorrow)\b|\bCFAbsoluteTimeGetCurrent\b"
            r"|\bNativeFinancialDay\s*\.\s*(?:current|instant)\s*\("
        ),
        "Take the time from the now closure of the session or service that the composition root passed in; only "
        "App, Mac, Widgets, Share and VeyrandiCLIClock name the system clock (docs/adr/0070-clock.md).",
        ("Sources",),
        exclude=CLOCK_OWNERS,
        folders=True,
    ),
    "core-codable": Rule(
        re.compile(r"^[ \t]*(?:@\w+\s+)*(?:(?:public|package|internal|indirect)\s+)*(?:struct|enum|extension)\s+[\w.]+"
                   r"\s*:[^{\n]*\b(?:Codable|Encodable|Decodable)\b", re.MULTILINE),
        "Keep domain records free of Codable; an adapter builds the validated record (docs/business-models.md).",
        ("Sources/VeyrandiCore",),
    ),
    "core-sendable": Rule(
        None,
        "Make the Core type Sendable (docs/numerical-contracts.md, docs/business-models.md).",
        ("Sources/VeyrandiCore",),
        core_without_sendable,
    ),
    "quantized-public-init": Rule(
        re.compile(r"\bpublic\s+init\b"),
        "Quantized evidence has no public initializer (docs/numerical-contracts.md).",
        ("Sources/VeyrandiCore/Domain/Numerics/QuantizedDecimal.swift",
         "Sources/VeyrandiCore/Domain/Numerics/QuantizedMoney.swift"),
    ),
    "time-zone-identifier": Rule(
        re.compile(r"\bTimeZone\s*\(\s*identifier\s*:"),
        "Read the time zone through DomainTimeZone (docs/adr/0040-primitives.md).",
        exclude=("Sources/VeyrandiCore/Domain/Primitives/DomainTimeZone.swift",),
    ),
    "key-material-owner": Rule(
        re.compile(r"\bkeyMaterial\b"),
        "Only the backup cryptography adapter reads key material (docs/adr/0018-data.md).",
        exclude=("Sources/VeyrandiIntegrations/Data/CryptoKitNativeBackupProtection.swift",
                 "Sources/VeyrandiIntegrations/Data/CryptoKitRestoreIntentProtection.swift"),
    ),
    "ai-key-owner": Rule(
        re.compile(r"\bNativeAIKeychain\b"),
        "Only the AI adapter and the app composition use the AI key store (docs/adr/0002-ai.md).",
        exclude=("Sources/VeyrandiIntegrations/AI", "App"),
    ),
    "store-restore-owner": Rule(
        re.compile(r"\bAppStore\s*\.\s*sync\s*\("),
        "Restore purchases only through the access store, after a person's action (docs/adr/0003-access.md).",
        exclude=("Sources/VeyrandiIntegrations/Access/StoreKitAccessStore.swift",),
    ),
    "overview-install-owner": Rule(
        re.compile(r"\bSwiftDataOverviewStore\s*\.\s*install\b"),
        "Only the restore transaction installs the overview store (docs/adr/0034-overview.md).",
        exclude=("Sources/VeyrandiPersistence/Data/SwiftDataLocalRegistryRestore.swift",),
    ),
    "store-log-step-name": Rule(
        re.compile(r"\bNativeStoreLog\s*\.\s*step\s*\(\s*[A-Za-z_(]"),
        "Name the step with a string literal; a name holds no path or user value (docs/adr/0006-app.md).",
    ),
    "pasteboard-local-only": Rule(
        None,
        "Copy with .localOnly and an .expirationDate (docs/adr/0054-sync.md).",
        find=pasteboard_without_limits,
    ),
    "debug-only-file": Rule(
        None,
        "Wrap the whole file in #if DEBUG: galleries and test books do not ship (docs/testing.md, "
        "docs/design/spec/10-motion-and-feedback.md).",
        find=outside_debug,
        names=("*Gallery*.swift", "NativeTestBook*.swift"),
    ),
    "widget-entry": Rule(
        None,
        "Give each widget a widgetURL and one VoiceOver element (docs/design/spec/16-widgets.md).",
        ("Widgets",),
        widget_without_entry,
        names=("*Widget.swift",),
    ),
    "widget-control": Rule(
        re.compile(r"\b(?:Button|Toggle)\s*[({]"),
        "A widget opens a destination; only the add-entry control acts (docs/design/spec/16-widgets.md).",
        ("Widgets",),
        exclude=("Widgets/AddEntryControl.swift",),
    ),
    "widget-motion": Rule(
        re.compile(r"\bwithAnimation\b|\.animation\s*\(|\.transition\s*\(|\.contentTransition\s*\("),
        "A widget has no custom motion (docs/design/spec/16-widgets.md).",
        ("Widgets",),
    ),
    "ui-test-hardware-key": Rule(
        re.compile(r"\btypeKey\s*\(|\bXCUIKeyboardKey\b"),
        "Type with the software keyboard; a hardware key hides it from later tests (docs/adr/0057-uitests.md).",
        ("UITests",),
    ),
    "ui-bundle-module": Rule(
        re.compile(r"\bBundle\s*\.\s*module\b"),
        "Use Bundle.veyrandiUI, Bundle.presentation, or resourceBundle; Bundle.module stops the process without its bundle "
        "(docs/adr/0067-veyrandi-ui.md).",
        ("Sources/VeyrandiPresentation", "Sources/VeyrandiUI"),
    ),
    "system-text-style": Rule(
        re.compile(r"\.font\(\s*\.(?:largeTitle|title|title2|title3|headline|callout|caption|caption2)\b"),
        "System text uses Body, Subheadline or Footnote (docs/design/spec/02-native-foundation-and-identity.md).",
        UI,
        exclude=DESIGN_SYSTEM,
    ),
    "system-text-weight": Rule(
        re.compile(r"\.(?:fontWeight|weight)\(\s*\.(?:semibold|bold|heavy|black)\b|\.bold\(\s*\)"),
        "System text is Regular or Medium (docs/design/spec/02-native-foundation-and-identity.md).",
        UI,
        exclude=DESIGN_SYSTEM,
    ),
    "spacing-scale": Rule(
        None,
        "Spacing and padding use the scale 4, 8, 12, 16, 20, 24, 28, 32 (DESIGN.md section 9).",
        UI,
        off_spacing_scale,
        exclude=DESIGN_SYSTEM,
    ),
    "literal-text-color": Rule(
        re.compile(r"\.(?:foregroundStyle|foregroundColor)\(\s*(?:Color\s*)?\.(?:white|black)\b"),
        "Text is .primary or .secondary; read other colors from the palette "
        "(docs/design/spec/02-native-foundation-and-identity.md).",
        UI,
        exclude=DESIGN_SYSTEM,
    ),
    "placeholder-ink": Rule(
        None,
        "Give the prompt, or the label of a field without a prompt, .foregroundStyle(Lumen.secondaryInk); the system "
        "placeholder color is too pale (docs/design/spec/09-visual-system.md).",
        ("Sources/VeyrandiUI",),
        placeholder_without_ink,
    ),
    "docked-action-bar": Rule(
        re.compile(r"\bsafeAreaBar\(\s*edge\s*:\s*(?:VerticalEdge\s*)?\.bottom\b"),
        "Dock an action with lumenDock { }; a button in a safeAreaBar takes touches about 15 points outside its edge "
        "(docs/adr/0019-design-system.md).",
        ("Sources/VeyrandiUI",),
        exclude=("Sources/VeyrandiUI/DesignSystem/LumenSurface.swift",),
    ),
    "corner-radius-literal": Rule(
        re.compile(r"\bcornerRadius\s*:\s*[0-9]"),
        "Read the radius from the design system; a screen adds no radius "
        "(docs/design/overview-visual-foundation.md).",
        UI,
        exclude=DESIGN_SYSTEM,
    ),
    "screen-blur": Rule(
        re.compile(r"\.blur\s*\("),
        "Screens set no blur of their own; the design system owns the veil (DESIGN.md section 9).",
        UI,
        exclude=DESIGN_SYSTEM,
    ),
    "direct-haptic": Rule(
        re.compile(r"\.sensoryFeedback\s*\(|\bUI(?:Impact|Notification|Selection)FeedbackGenerator\b"),
        "Play feedback through NativeHaptics so the Haptics switch applies "
        "(docs/design/spec/10-motion-and-feedback.md).",
        UI,
        exclude=("Sources/VeyrandiUI/Preferences/NativeHaptics.swift",),
    ),
    "device-idiom": Rule(
        re.compile(r"\buserInterfaceIdiom\b|\bUIDevice\s*\.\s*current\s*\.\s*model\b"),
        "Choose a layout by the available width, not by the device "
        "(docs/design/spec/11-iphone-ipad-accessibility-and-localization.md).",
        UI,
    ),
    "minimum-scale-factor": Rule(
        None,
        "A title shrinks to 0.7 at most (docs/design/spec/11-iphone-ipad-accessibility-and-localization.md).",
        UI,
        small_scale_factor,
    ),
    "tap-gesture": Rule(
        re.compile(r"\.onTapGesture\b"),
        "Use a Button: an action cannot depend on a touch-only gesture "
        "(docs/design/spec/11-iphone-ipad-accessibility-and-localization.md).",
        UI,
    ),
    "ad-hoc-formatter": Rule(
        re.compile(r"\bDateFormatter\s*\(|\bNumberFormatter\s*\(|\bString\s*\(\s*format\s*:"),
        "Format with the shared FormatStyle helpers (docs/design/spec/11-iphone-ipad-accessibility-and-localization.md).",
        UI,
    ),
    "locale-digits": Rule(
        re.compile(r"\bText\s*\(\s*(?:verbatim\s*:\s*)?String\s*\((?!\s*(?!format\b)\w+\s*:)"),
        "Give the number to Text with a format, such as Text(count, format: .number): String(_:) always writes the "
        "digits 0-9 (docs/design/spec/11-iphone-ipad-accessibility-and-localization.md).",
        UI,
    ),
    "locale-current": Rule(
        re.compile(r"\bLocale\s*\.\s*(?:current|autoupdatingCurrent)\b"),
        "Read the locale from the environment; the interface language is the app language "
        "(docs/design/spec/11-iphone-ipad-accessibility-and-localization.md).",
        UI,
    ),
    "color-picker": Rule(
        re.compile(r"\bColorPicker\b"),
        "A person chooses a category color from the eight-color set (docs/design/spec/09-visual-system.md).",
        UI,
    ),
    "mac-ui-import": Rule(
        re.compile(r"\bimport\s+VeyrandiUI\b"),
        "The Mac ledger uses Core, Application, Persistence, Integrations and Presentation; it does not link VeyrandiUI "
        "(docs/architecture/module-contracts.md).",
        ("Mac",),
    ),
    "widget-file-write": Rule(
        re.compile(r"\.write\s*\(\s*to\s*:|\bcreateFile\s*\(|\b(?:copyItem|moveItem|removeItem|replaceItemAt)\s*\("),
        "Only the host app writes the shared snapshot; a widget reads it (docs/adr/0055-system-surfaces.md).",
        ("Widgets",),
    ),
    "runtime-type-name": Rule(
        re.compile(r"\bString\s*\(\s*(?:describing|reflecting)\s*:\s*type\s*\(\s*of\s*:|\\\(\s*type\s*\(\s*of\s*:"),
        "Order and compare records by DomainEntity.stableTag, not by the runtime type name "
        "(docs/adr/0040-primitives.md).",
        ("Sources",),
    ),
    "orb-playback-timer": Rule(
        re.compile(r"\bTimer\b|\bTimelineView\b|\bDispatchSource\b"),
        "OrbPlayback owns no timer; the view clock supplies the time (docs/adr/0056-thinking-orbs.md).",
        ("Sources/VeyrandiUI/ThinkingOrbs/OrbPlayback.swift",),
    ),
    "live-ai-flag": Rule(
        None,
        "Put the live AI tests inside #if VEYRANDI_LIVE_AI (docs/adr/0062-veyrandi-integrations-tests.md).",
        ("Tests/VeyrandiIntegrationsTests/Live",),
        live_test_outside_flag,
    ),
    "continuous-corners": Rule(
        re.compile(r"\bstyle\s*:\s*\.circular\b|\bRoundedCornerStyle\s*\.\s*circular\b"),
        "Keep continuous corners, the default style of RoundedRectangle (docs/design/spec/09-visual-system.md).",
        UI,
        exclude=DESIGN_SYSTEM,
    ),
    "accessibility-unhide": Rule(
        re.compile(r"\.accessibilityHidden\s*\(\s*false\s*\)"),
        "Leave a decorative mark hidden from VoiceOver (docs/adr/0034-overview.md).",
        UI,
    ),
    "norn-mark": Rule(
        re.compile(r"\"[^\"\n]*\bNorn"),
        "The Norn companion stays out of the app surfaces (docs/design/spec/09-visual-system.md).",
        UI,
        strings=True,
    ),
    "approx-space": Rule(
        re.compile("\u2248 "),
        "Write a no-break space after \u2248 so the estimate mark stays with its amount "
        "(docs/design/spec/02-native-foundation-and-identity.md).",
        UI,
        strings=True,
    ),
    "ai-sparkle-symbol": Rule(
        re.compile(r"\"(?:[\w.]*\.)?sparkles?(?:\.[\w.]*)?\""),
        "The Thinking Orb is the AI mark; do not use the sparkle symbol (docs/design/spec/10-motion-and-feedback.md).",
        UI,
        strings=True,
    ),
    "directional-symbol": Rule(
        re.compile(
            r"\"(?:chevron|arrow|arrowshape|arrowtriangle)(?:\.compact)?\.(?:left|right)"
            r"(?!\.(?:arrow|and)\b)(?:\.[\w.]*)?\""
        ),
        "A symbol that points along the reading direction uses its forward or backward name, such as "
        "chevron.forward, so it mirrors in a right-to-left layout "
        "(docs/design/spec/11-iphone-ipad-accessibility-and-localization.md).",
        UI,
        strings=True,
    ),
}
Counts = dict[str, dict[str, int]]


def area(path: str, folders: bool = False) -> str:
    parts = path.split("/")
    if parts[0] != "Sources":
        return parts[0]
    return "/".join(parts[:3] if folders and len(parts) > 3 else parts[:2])


def line_of(text: str, index: int) -> int:
    return text.count("\n", 0, index) + 1


def import_errors(code_by_path: dict[str, str], policy: dict) -> list[str]:
    modules: dict[str, list[str]] = policy["modules"]
    exceptions: dict[str, list[str]] = policy.get("files", {})
    errors: list[str] = []
    used: dict[str, set[str]] = defaultdict(set)
    used_exceptions: set[tuple[str, str]] = set()
    seen: set[str] = set()
    for path, text in code_by_path.items():
        parts = path.split("/")
        if parts[0] != "Sources" or len(parts) < 3:
            continue
        module = parts[1]
        seen.add(module)
        if module not in modules:
            errors.append(f"{path}: module {module} has no entry in {POLICY.relative_to(ROOT)}.")
            continue
        for match in IMPORT.finditer(text):
            name = match.group(1)
            if name in modules[module]:
                used[module].add(name)
            elif name in exceptions.get(path, []):
                used_exceptions.add((path, name))
            else:
                errors.append(
                    f"{path}:{line_of(text, match.start())}: {module} cannot import {name}. "
                    "Move the code to a module that owns this framework (docs/architecture/module-contracts.md)."
                )
    for module, allowed in modules.items():
        if module not in seen:
            errors.append(f"{POLICY.relative_to(ROOT)}: module {module} has no source files. Remove its entry.")
            continue
        for name in sorted(set(allowed) - used[module]):
            errors.append(f"{POLICY.relative_to(ROOT)}: {module} allows {name}, but no file imports it. Remove {name}.")
    for path, names in exceptions.items():
        parts = path.split("/")
        module_allowed = modules.get(parts[1], []) if len(parts) > 2 else []
        for name in names:
            if name in module_allowed:
                errors.append(f"{POLICY.relative_to(ROOT)}: the module already allows {name} in {path}. "
                              "Remove the exception.")
            elif (path, name) not in used_exceptions:
                errors.append(f"{POLICY.relative_to(ROOT)}: {path} does not import {name}. Remove the exception.")
    return errors


def occurrences(code_by_path: dict[str, str], rule: str,
                text_by_path: dict[str, str] | None = None) -> list[tuple[str, int]]:
    selected = RULES[rule]
    selected_text = text_by_path if selected.strings and text_by_path is not None else code_by_path
    return [
        (path, line_of(text, match.start()))
        for path, text in selected_text.items()
        if selected.applies(path)
        for match in selected.matches(text)
        if not selected.permits(path, match)
    ]


def counts(code_by_path: dict[str, str], text_by_path: dict[str, str] | None = None) -> Counts:
    result: Counts = {}
    for rule in RULES:
        per_area: dict[str, int] = defaultdict(int)
        for path, _ in occurrences(code_by_path, rule, text_by_path):
            per_area[area(path, RULES[rule].folders)] += 1
        result[rule] = dict(sorted(per_area.items()))
    return result


def compare(baseline: Counts, actual: Counts) -> tuple[list[str], list[str]]:
    grew: list[str] = []
    shrank: list[str] = []
    for rule in sorted(set(baseline) - set(RULES)):
        grew.append(f"{BASELINE.name}: unknown rule {rule}. Remove it.")
    for rule, selected in RULES.items():
        advice = selected.advice
        old, new = baseline.get(rule, {}), actual.get(rule, {})
        if selected.hard:
            if any(old.values()):
                grew.append(f"{BASELINE.name}: {rule} is a hard rule and has no baseline. Remove its counts.")
            for name, after in sorted(new.items()):
                if after:
                    grew.append(f"{name}: {after} {rule}, none allowed. {advice} "
                                f"List them: python3 tools/swift_rules.py list {rule} {name}")
            continue
        for name in sorted(set(old) | set(new)):
            before, after = old.get(name, 0), new.get(name, 0)
            if after > before:
                grew.append(
                    f"{name}: {after} {rule}, baseline {before}. {advice} "
                    f"List them: python3 tools/swift_rules.py list {rule} {name}"
                )
            elif after < before:
                shrank.append(f"{name}: {after} {rule}, baseline {before}. Run python3 tools/swift_rules.py update.")
    return grew, shrank


def read_baseline() -> Counts:
    return json.loads(BASELINE.read_text(encoding="utf-8")) if BASELINE.exists() else {}


def write_baseline(actual: Counts) -> None:
    trimmed = {
        rule: {name: n for name, n in per_area.items() if n}
        for rule, per_area in actual.items()
        if not RULES[rule].hard
    }
    BASELINE.write_text(json.dumps(trimmed, indent=2, sort_keys=True) + "\n", encoding="utf-8")


def command_check(_: argparse.Namespace) -> int:
    code_by_path, text_by_path = both_sources()
    errors = import_errors(code_by_path, json.loads(POLICY.read_text(encoding="utf-8")))
    grew, shrank = compare(read_baseline(), counts(code_by_path, text_by_path))
    findings = errors + grew + shrank
    for finding in findings:
        print(finding)
    return 1 if findings else 0


def command_update(args: argparse.Namespace) -> int:
    if not BASELINE.exists() and not args.init:
        print(f"{BASELINE.name} is missing. Use --init only to start a new baseline.")
        return 1
    actual = counts(*both_sources())
    known = {rule: per_area for rule, per_area in read_baseline().items() if rule in RULES}
    grew, _ = compare(
        known, {rule: per_area for rule, per_area in actual.items() if rule in known or RULES[rule].hard}
    )
    if grew and BASELINE.exists():
        print("The baseline cannot grow.", *grew, sep="\n  ")
        return 1
    write_baseline(actual)
    return 0


def command_list(args: argparse.Namespace) -> int:
    target = (args.path or "").rstrip("/")
    for path, line in occurrences(sources(), args.rule, sources(keep_strings=True)):
        if not target or path == target or path.startswith(target + "/"):
            print(f"{path}:{line}")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("check", help="fail on a forbidden import or a count above the baseline").set_defaults(
        run=command_check
    )
    update = sub.add_parser("update", help="shrink the baseline to the current counts")
    update.add_argument("--init", action="store_true", help="create a missing baseline from the current counts")
    update.set_defaults(run=command_update)
    listing = sub.add_parser("list", help="print each occurrence of a rule")
    listing.add_argument("rule", choices=sorted(RULES))
    listing.add_argument("path", nargs="?", help="a path prefix such as Sources/VeyrandiUI")
    listing.set_defaults(run=command_list)
    args = parser.parse_args()
    return args.run(args)


if __name__ == "__main__":
    sys.exit(main())
