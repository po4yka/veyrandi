## Decision

Replace only active Xcode/SDK pins with Xcode 27.2, build 27B52, SDK 27.2. Runtime versions and builds (27.0 / 24A434, 27.1 / 24A94425, 26.5 / 23F77) are separate values and stay unchanged. Keep profile keys and reviewed reference files; the `xcode27.1-ios27.0` key names the Duo-era profile and is not renamed, because a rename would move the reference directory.

The profiles `xcode27-ios26.5` and `xcode27-ios27` keep their original Xcode 27.0 tuple, as the `upgrade-xcode-27-1` design records. Only `xcode27.1-ios27.0` receives the 27B52 / 27.2 tuple. The CI metadata boundary and Apple setup action accept exactly the new tuple and reject the retired 27A9275 / 27.1 tuple and the earlier 27A266a / 27.0 tuple. Registration permits comparison with the retained references; it does not claim identical renders.

Regenerate project metadata from project.yml and keep unrelated contributor edits. Historical evidence and archived records keep their original toolchain attribution.

## TDD and validation

Update the public metadata and snapshot environment tests first. Observe their expected failure against the 27.1 pins, then change the minimal pins and observe green. Add an explicit retired 27.1 rejection case. This is tooling TDD, not a product behavior red.

Run focused Python tooling tests, project verification, strict OpenSpec validation and diff checks. Full check, fresh semantic analysis, normal native qualification and unchanged snapshot comparison stay pending parent execution. No recording, image acceptance, changed visual threshold or SDK/runtime fallback is authorized.
