## Decision

Replace only active Xcode/SDK pins with Xcode 27.1, build 27A9275, SDK 27.1. Runtime version 27.0 and runtime build 24A434 are separate values and stay unchanged. The local iOS 26.5 profile also retains runtime/build/device identity. Keep profile keys and reviewed reference files; registration permits comparison with the retained references, not a claim that the new environment renders identically.

The CI metadata boundary and Apple setup action must accept exactly the new tuple and reject the retired tuple. Update existing synthetic identity fixtures to the current tuple. Keep historical evidence, native measured iOS 27.0 comments and initial-setup history intact. Regenerate project metadata from project.yml and preserve all other contributors' generated source registrations.

The later `adapt-iphone-duo` change supersedes profile registration and image
acceptance in this change. Historical profiles retain their original Xcode and
SDK tuples. The current build uses the separate `xcode27.1-ios27.0` profile,
with explicitly recorded and reviewed candidates followed by comparison mode.
CI still rejects the previous compiler tuple; historical screenshot profiles
remain available only with their exact original toolchains.

## TDD and validation

Update the existing public metadata and snapshot environment tests first. Observe their expected failure against the old active pins, then change the minimal pins and observe green. Add an explicit retired-Xcode/SDK rejection case. This is tooling TDD; the missing SDK is not a product behavior red.

Run focused Python tooling tests, project generation/verification, strict OpenSpec validation and diff checks. Full check, fresh semantic analysis, normal native qualification and unchanged snapshot comparison remain required and pending parent execution. No recording, image acceptance, changed visual threshold or SDK/runtime fallback is authorized.
