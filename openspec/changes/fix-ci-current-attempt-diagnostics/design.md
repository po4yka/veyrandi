# Design

## Context

See proposal.md. The action already supplies a unique job suffix, but only artifact names use it. The exporter scans every tests-*.xcresult in .local-output. Native execution already has a child receipt; it currently lacks workflow identity and result path.

## Goals / Non-Goals

Bind native SDK input and compact artifact output to one run, attempt, commit and job. Preserve the original SDK error for a damaged current result. Do not change native tests, snapshot recording, shared Products, or the existing full-upload globs.

## Decisions

- Pass the existing action suffix through the required VEYRANDI_DIAGNOSTIC_JOB environment value. This keeps the public collection command stable while removing implicit global discovery.
- Store identity, checkout and exact result path in the existing native receipt before the native command. Update that receipt through the existing finally path. No additional registry is needed.
- Require the receipt to match the current workflow and job. Reject symlinks, path traversal, foreign identities and unsafe result locations before SDK access. Non-native jobs explicitly have no native results to export. A native job without a valid receipt fails collection.
- Pass an explicit bundle list to the exporter. Read each selected summary through xcresulttool, including when a cached summary exists. Preserve exact failed identities and keepAlways PNG/TXT exports. Do not fall back to the old global bundle scan.
- Retain compact output under compact-test-diagnostics/<run>-<attempt>/<job>. Existing bounded ordinary log and package-coverage copies remain diagnostic context, not proof of current native acceptance. Only selected native JSON and attachments enter the current compact output.
- Keep collector command limits at 60/180 seconds and existing cancellation ownership. Keep the full upload contents, ten-minute bound, conditions and retention unchanged.

## Risks / Trade-offs

- A crash before native result registration provides no selectable result. Collection fails explicitly; the existing full artifact upload remains available.
- Existing full-upload globs can include historical files. They remain unchanged in this bounded fix and are not evidence of current-attempt native acceptance.
- Controlled Python SDK responses prove diagnostic routing and rejection, not an iOS test pass. Hosted acceptance remains pending until an actual current-head CI run completes.
