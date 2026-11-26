# 0066. Decisions in VeyrandiStoreKitTests

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### StoreKit tests

- SKTestSession state is process-wide, so the suite runs serialized against the local configuration file. (`Tests/VeyrandiStoreKitTests/StoreKitAccessStoreTests.swift`)
- StoreKit applies a local session change asynchronously. State checks poll with a bound. (`Tests/VeyrandiStoreKitTests/StoreKitAccessStoreTests.swift`)
- StoreKit may never answer a simulated purchase error. That must fail the test and not stop the run. (`Tests/VeyrandiStoreKitTests/StoreKitAccessStoreTests.swift`)
