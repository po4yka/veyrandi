# Add a financial source connector

Status: Planned contributor workflow. The SDK, registry, and conformance suite
must be implemented first; this document does not claim they are available.

## Extension path

1. Verify official API access, read permissions, regions, data rights, account
   eligibility, costs, and any backend/approval requirement. An operator-backend
   requirement makes the source unavailable under [product decisions](../product-decisions.md).
   Review supported direct client/provider-hosted routes without publisher
   secrets. Record unsupported datasets and history limits. Avoid an SDK until
   the current need justifies it.
2. Reserve a unique connector ID. Add the manifest and source-contract notes
   under the future adapter convention defined in [architecture](architecture.md).
3. Implement the current connector contract with scoped host transport and
   credential handles. Decode provider data into normalized evidence; never
   mutate the ledger or perform payment, trade, or withdrawal operations.
4. Add synthetic response fixtures and public conformance tests. Verify amounts,
   account scope, pages, duplicate IDs, source corrections, incomplete payloads,
   cancellation, rate limits, credential expiry and unsupported operations.
5. Register the adapter explicitly in app composition and declare any required
   build resources. A second connector must use this path without modifying
   core ledger calculations, authorization rules, or generic sync orchestration.
6. Run applicable checks and submit the adapter, manifest, tests, coverage notes,
   privacy data flow, and maintainer information for review. Real-service checks
   use separately authorized test access; they never commit real account data.
7. Offer the reviewed connector in an app build. Start availability disabled or
   limited when access is not ready; declare effective capability differences.

## Conformance and review

The future shared suite must verify public invariants with source-specific
assertions. A helper that only returns canned success is not integration proof.
Keep evidence levels distinct: normalization tests, host contract tests,
authorized provider sandbox checks, and supported-device acceptance.

Review declared request and authentication origins, selected-account enforcement,
key scopes, dependencies/licenses, limits, idempotent ingestion, source semantics,
error redaction, privacy declarations, and contribution ownership. Compiled code
shares the app process and must be trusted before release.

API response or contract changes fail affected parsing visibly. Update the
current adapter contract and tests directly under the pre-release policy.
Retain external provider API revision declarations; do not add old app-store
format compatibility or database migrations. A disabled adapter stops network
access and preserves accepted records. Users can inspect gaps, disconnect, and
use normal file/manual recovery.

## Completion criterion

Adding an independent second source changes only adapter source, manifest,
source-specific tests, registry composition, and required build wiring. Any
necessary new shared capability needs a bounded contract change and tests;
it must not be hidden inside a provider branch in the ledger.
