# 0016. Decisions in Connectors

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Connectors

- Evidence is validated against its captured source only. It grants no restored access. (`Sources/VeyrandiApplication/Connectors/NativeConnectorEvidenceValidation.swift`)
- The store generation orders reads only inside one access generation. A sync rebuild raises the access generation and can repeat a store generation. (`Sources/VeyrandiApplication/Connectors/NativeConnectorEvidenceValidation.swift`)
- The store keeps only the newest receipts. The first receipt of a connection either starts it or continues receipts that left the store. (`Sources/VeyrandiApplication/Connectors/NativeConnectorEvidenceValidation.swift`)
- The host reserves the authorization before any await. The initiating task owns dispatch and its cancellation. (`Sources/VeyrandiApplication/Connectors/NativeConnectorHost.swift`)
- Every joining caller passes the current authority gate before it waits on the retained promise. (`Sources/VeyrandiApplication/Connectors/NativeConnectorHost.swift`)
- A duplicate keeps this promise across its authority await, even after the host removes the completed ownership. (`Sources/VeyrandiApplication/Connectors/NativeConnectorHost.swift`)
- Read scopes are datasets. They are not provider execution permissions. (`Sources/VeyrandiApplication/Connectors/NativeConnectorManifest.swift`)
- Source evidence is immutable. No field can activate an adapter or convey a credential. (`Sources/VeyrandiApplication/Connectors/NativeConnectorProvenance.swift`)
- SourceReadGrant is a protected credential handle only. It has no payment, trade or withdrawal authority. (`Sources/VeyrandiApplication/Connectors/NativeSourceReadGrant.swift`)
- The platform adapter owns its credential setup. The host accepts only read handles and checked accounts. (`Sources/VeyrandiApplication/Connectors/NativeSourceReadGrant.swift`)

### VeyrandiPersistence: Connectors

- The store keeps the newest receipts up to the limit. The receipt of the current state of each connection always stays, so each connection keeps its evidence. (`Sources/VeyrandiPersistence/Connectors/ConnectorWireState.swift`)
- A sync rebuild raises the access generation of the book. Connections and receipts of an earlier generation stay readable as evidence, but the store refuses to continue them. (`Sources/VeyrandiPersistence/Connectors/ConnectorWireState.swift`)
- A grant continues only inside the access revision of its last receipt. After an access change, such as a sync rebuild, the connection stays as evidence and the person starts a new connection. (`Sources/VeyrandiPersistence/Connectors/SwiftDataConnectorStore.swift`)
