# Day 5 — EBS Snapshot Lifecycle

## Objective

Create a recoverable point-in-time backup of the persistent EBS data and control snapshot growth.

## Snapshot workflow

The automation performed:

1. Validate the target EBS volume.
2. Create an EBS snapshot.
3. Wait for `snapshot-completed`.
4. Inspect snapshot metadata.
5. Apply project/backup tags.
6. List project snapshots.
7. Sort snapshots by creation time.
8. Keep the newest three.
9. Delete older snapshots.

## Retention policy

The project used:

```text
Retention = latest 3 snapshots
```

The retention logic was implemented with AWS CLI/Bash because the AWS Academy environment restricted the IAM capabilities required for the preferred DLM workflow.

## Why snapshot the EBS volume?

The Golden AMI protects the reusable compute baseline.

The EBS snapshot protects the persistent data.

That gives the recovery workflow two independent artifacts:

```text
Golden AMI  → compute recovery
Snapshot    → data recovery
```

## Tags

Snapshots were tagged with project/lifecycle metadata so they could be discovered without relying on hard-coded snapshot IDs.

## Engineering takeaway

Backup automation is incomplete without retention. Creating snapshots indefinitely would create unnecessary storage and operational overhead, so the project added a simple retention policy.
