# Architecture

## Logical architecture

```text
                         ┌───────────────────────┐
                         │   Ubuntu 24.04 EC2    │
                         │   Day 1 baseline      │
                         │   Nginx + IMDSv2      │
                         └───────────┬───────────┘
                                     │
                              Create Image
                                     │
                                     ▼
                         ┌───────────────────────┐
                         │      Golden AMI       │
                         │  Reusable compute     │
                         │       baseline        │
                         └───────────┬───────────┘
                                     │
                         ┌───────────┴───────────┐
                         │                       │
                         ▼                       ▼
              ┌──────────────────┐    ┌──────────────────┐
              │ Launch Template  │    │ Disaster Recovery│
              │ AMI + SG +       │    │ replacement EC2  │
              │ User Data +      │    │ from Golden AMI  │
              │ IMDSv2           │    └────────┬─────────┘
              └────────┬─────────┘             │
                       │                       │
                       ▼                       │
                Repeatable EC2                │
                       │                       │
                       ▼                       │
                ┌───────────────┐              │
                │ gp3 EBS Volume│──────────────┘
                │ /data         │
                └───────┬───────┘
                        │
                    Snapshot
                        │
                        ▼
                ┌─────────────────┐
                │ EBS Snapshot    │
                │ Latest 3 kept   │
                └────────┬────────┘
                         │
                         ▼
                Restore new gp3
                         │
                         ▼
                 Attach + Mount
                         │
                         ▼
                 Verify data
```

## Responsibility of each artifact

| Artifact | Responsibility |
|---|---|
| EC2 | Runtime compute |
| Golden AMI | Reusable OS/application baseline |
| Launch Template | Repeatable EC2 launch configuration |
| User Data | Boot-time configuration |
| EBS gp3 | Persistent application data |
| EBS Snapshot | Point-in-time data recovery |
| Bash/AWS CLI | Automation and orchestration |
| SSM / SSH | Recovery verification access |

## Design principle

The project intentionally separates **reproducible infrastructure state** from **mutable data**.

```text
Golden AMI
    └── "How the server should look"

EBS Snapshot
    └── "What persistent data existed at backup time"
```

That separation is what allows the compute instance to be discarded and rebuilt without treating the server itself as the source of truth.
