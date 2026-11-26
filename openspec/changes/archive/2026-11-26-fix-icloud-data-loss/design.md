## Context
The ledger commits independently of the sync cursor. The current inline ciphertext limit can reject a valid ledger command. The same zone name can refer to two successive copies.

## Decisions
Save rejected command bodies in the ledger transaction. Use one authenticated ciphertext and one CloudKit record per command. Put large ciphertext in an asset. Give each cloud copy an immutable physical identity. Keep the deletion target through local cleanup and retries.

## Risks / Trade-offs
The new local and cloud formats apply to development data. Account and transfer failures must leave enough information to retry safely.
