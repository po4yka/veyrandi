# 0043. Decisions in RecoveryRestore

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiCore: Restore

- Imported history is evidence. It is never part of the destination execution journal. (`Sources/VeyrandiCore/Domain/RecoveryRestore/ImportedLedgerReceipt.swift`)
- LedgerRestore.rebuild creates a separate book. The original command provenance never gives execution authority in the destination. (`Sources/VeyrandiCore/Domain/RecoveryRestore/LedgerRestore.swift`)
