# J-013 — Connect a read-only account

Status: Planned.

## Goal and linked features

Add selected institution history without overlapping existing manual records. Uses F-090, F-005, F-022, F-024, F-089, and F-088.

## Preconditions

The user wants a read-only connection. The live eligibility list supports the institution, region, and account type. A manual ledger already covers dates through September 30 in this synthetic example.

## Main path

1. Search eligible institutions and inspect data coverage, recipients, access rights, and any required entitlement.
2. Start the supported authentication flow and complete its additional verification.
3. Select one account and an October 1 import start date. Inspect the available history depth.
4. Match the source account to the existing ledger account and review the import preview.
5. Confirm the selected history. Open connection status, account details, and any review candidates.

## Result

Only the selected account is connected. Available records from the accepted start date enter the reviewed ledger flow. Earlier manual history remains intact and no execution permission was granted.

## Recovery and alternatives

Unsupported coverage offers file or manual entry before authorization. Cancelled or failed authentication creates no active connection. Unavailable history is reported rather than presented as an empty complete period.

## Decisions

Choose providers, regions, entitlements, and authentication method. Account selection and import cutover require explicit user review.
