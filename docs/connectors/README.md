# Financial connector plugins

Status: rules only. The connector host, the registry, authorization, account binding,
and evidence validation exist in `Sources/VeyrandiApplication/Connectors` with tests.
No live provider adapter and no screen exist. This family covers read-only financial
data ingestion.

## Product contract

People can discover eligible sources, approve limited access, choose accounts,
preview available history, and keep finance records current. Sources include
banks, digital banks, brokerages, exchanges, payment services, and other account
systems. Coverage belongs to each adapter; a common host does not promise access
to every institution, country, instrument, or historical event.

A plugin is reviewed Swift source in this repository, bundled in an app build.
A contributor adds one adapter, its manifest, synthetic contract tests, and a
registry entry. Users receive the connector through an app update. The app does
not download executable plugins, run provider scripts, or load arbitrary modules.
Configuration can select a reviewed adapter; it cannot add new executable behavior.
This choice follows [App Review section 2.5.2](https://developer.apple.com/app-store/review/guidelines/#software-requirements); it is a planning decision, not store approval.

Read [architecture](architecture.md), [source contracts](source-contracts.md),
[contributor instructions](contributing.md), and [implementation tasks](implementation-plan.md).
The [feature registry](../features/README.md) adds F-240–F-252; the
[journey registry](../journeys/README.md) adds J-150–J-161.

## Boundaries

- F-090–F-092 own read-only connection experience, retained history, and settlement.
  F-240–F-252 define the extensible host, adapter contracts, and source-specific data.
- F-005–F-007 own accounts and monetary rules; F-022/F-024 own import review;
  F-041/F-042 own trades, holdings, and valuation. A feed supplies evidence, not
  another financial calculator or a direct ledger writer.
- F-094 is the app's personal data API. It is separate from credentials that
  grant access to a financial source. AI routes and Shortcuts are also separate.
- Read-only source access cannot execute payment, trade, withdrawal, staking,
  borrowing, or card-control requests. Provider-action features need separate
  authority and implementation specifications.

Authentication, geography, provider approval, data rights, fees, commercial
contracts, and required backends are declared per source. The accepted
[product decisions](../product-decisions.md) exclude an operator server or proxy.
A source requiring one stays unavailable. A provider-hosted intermediary needs
a supported direct client route, reviewed recipients and rights, and no embedded
publisher secret. Prioritize fiat evidence for EU, US, RF and Georgia; planned
investment/exchange coverage remains separate later scope, not live support.
