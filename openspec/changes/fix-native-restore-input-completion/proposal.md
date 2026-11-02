# Proposal

## Why

The original Backup restore journey records an own-AUT InputAccessoryBar stack before file choice. NativeDataRestore keeps its explicit keyboard toolbar even when recovery code is not focused. The source host is a bounded candidate; the exact invalid dimension and SDK cause remain unlocalized.

## What Changes

- Replace only Restore's keyboard Done host with a native confirmation action while recovery code is focused.
- Preserve its existing Done command, label and identifier with a complete whole-Button min44 target.
- Leave file import, name/code input, retained preparation, review, retries, cancellation, permissions and secret wiping unchanged.
- Give only the test's initial system file destination a separate bounded readiness wait. Keep application-action waits and actual delivery assertions unchanged.
- Extend the existing code Done activation with explicit target geometry and secret-safe retention checks. Capture only the native Done bar; never attach the recovery code or its AX tree.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `service-models`: native local-restore recovery-code completion without an inherited keyboard toolbar.

## Impact

NativeDataRestore.swift, the original NativeBackupTests.swift journey, one shared test assertion helper and this change. The existing system destination wait remains60seconds. The helper needs project regeneration with the complete test integration. No storage, export, encryption, dependency, parser, entitlement or permission change. No Account, Overview or other production keyboard host is included.
