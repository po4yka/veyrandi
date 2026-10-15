# Design

## Context

The current testing guide requires an opt-in real-model lane and mandatory controlled readiness/failure tests. The real-model method is present in normal binaries with a runtime-disabled Swift Testing trait. That emits a skip instead of omitting qualification from the normal inventory.

## Decision

Use the explicit Swift compiler condition VEYRANDI_RUN_ON_DEVICE_ANALYSIS only around the method's Test attribute. Keep the entire method and its helper compiled in every build, preserving full compiler and semantic coverage. Normal discovery does not register this optional method and gains no model-generation evidence. Explicit qualification defines the condition with -Xswiftc -DVEYRANDI_RUN_ON_DEVICE_ANALYSIS, then selects the existing real test. Do not retain the former environment-variable registration path.

The method's real adapter, readiness failure, SQLite history/reopen, unchanged ledger and replay assertions remain byte-identical. Mandatory unavailable/unsupported, consent and service recovery tests remain registered and unchanged. No result verifier exception, test target exclusion, platform filter, fake model or host setting change is needed.

## Verification

The retained complete native command and current source-check log show the actual unwanted skip. Confirm its registration source matches Main before using that red. After correction, inspect normal compiled discovery and run the full Integrations bundle with zero skips; separately list and execute the explicitly compiled capability test on the available Mac. The existing native verifier remains strict. Fresh Simulator/unit and composed compiler checks remain required; a host model pass does not prove Simulator model support.

## Risks

The documented qualification invocation changes. Update its one current call site; historical evidence keeps its actual earlier command. A newly unavailable model remains a real qualification failure and must not be waived. This is a validation registration change, not new AI feature acceptance.
