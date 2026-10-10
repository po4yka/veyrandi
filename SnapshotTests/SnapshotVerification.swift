import SnapshotTesting
import UIKit
import XCTest

/// Compares an image with the reviewed baseline of the active snapshot profile, in `Baselines/<profile>` next to the
/// calling test file. A normal run compares and never records. `VEYRANDI_RECORD_SNAPSHOTS=1` records candidates for
/// review (`tools/record-snapshots.sh`).
@MainActor
func verifyReviewedSnapshot<Value>(
    of value: Value, as snapshotting: Snapshotting<Value, UIImage>, file: StaticString, testName: String,
    line: UInt
) {
    let environment = ProcessInfo.processInfo.environment
    guard let profile = environment["VEYRANDI_SNAPSHOT_PROFILE"],
        profile.range(of: #"^[A-Za-z0-9][A-Za-z0-9._-]*$"#, options: .regularExpression) != nil
    else {
        XCTFail("Set VEYRANDI_SNAPSHOT_PROFILE to a validated snapshot profile.", file: file, line: line)
        return
    }
    let baselineDirectory = URL(fileURLWithPath: String(describing: file))
        .deletingLastPathComponent()
        .appendingPathComponent("Baselines", isDirectory: true)
        .appendingPathComponent(profile, isDirectory: true)
    let record: SnapshotTestingConfiguration.Record =
        environment["VEYRANDI_RECORD_SNAPSHOTS"] == "1" ? .all : .never
    let failure = verifySnapshot(
        of: value,
        as: snapshotting,
        record: record,
        snapshotDirectory: baselineDirectory.path,
        file: file,
        testName: testName
    )
    if let failure {
        XCTFail(failure, file: file, line: line)
    }
}
