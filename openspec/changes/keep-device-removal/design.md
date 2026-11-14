## Context

See proposal.md - Why. Each device record is one CloudKit record that its device rewrites on every sync, and Remove
device rewrites the same record. The removed flag is inside the sealed payload, so iCloud cannot refuse the overwrite.
The per-book sync queue serializes engines of one device only.

## Goals / Non-Goals

**Goals:** a removal survives a concurrent sync of the removed device; only the device's own account can remove it.

**Non-Goals:** key rotation on removal (removal stays cooperative); a list of devices of other people.

## Decisions

- **A removal record for each device.** Format `veyrandi-sync-removal-1`, object ID derived from the device ID,
  sealed like a command, payload `{device, removed}`. Remove device writes `removed: true`; the first sync of a
  fresh state writes `removed: false` for this device before its first download, so the kit join and the share-link
  join both clear it. The device write of a sync writes only the device
  record, which no longer carries a removed flag. Alternative: a conditional write with change tags. Rejected: it
  needs a stored change tag for each record and still lets another editor remove a device.
- **The accounts come from iCloud.** The transport reports the creator and the last writer of each fetched record
  (`creatorUserRecordID`, `lastModifiedUserRecordID`, with the current-user placeholder mapped to this account). A
  removal applies only when its writer is the creator of the device record it names. An editor of a shared book can
  write over a device record, but not change its creator. The sealed account digest is written by the device and can
  be copied, so it is not used for this check.
- **Device records before removals.** A download applies device records first, then removals, so a full download
  of a new device sees the device before its removal.
- **Queue key.** The per-book queue is keyed by book and ledger device ID: the engines of one device still run one
  at a time, and test devices that share a process can interleave.

## Risks / Trade-offs

- [A removal arrives for a device that this device never saw] → It is skipped; that device is not listed here.
- [A device that ignores the removal keeps reading records] → Unchanged: removal is cooperative, as documented.
- [Remove and Join race on the same removal record] → Both are deliberate actions; the later write wins.
- [Another account writes `removed: false` over a removal before the removed device downloads it] → The device
  ignores that write and counts it as unreadable, but the overwritten removal is lost; Remove device again.
- [A rejected removal stays counted as unreadable until someone writes that removal record again] → Accepted.

## Migration Plan

None. The data is unreleased; the device record format changes directly.
