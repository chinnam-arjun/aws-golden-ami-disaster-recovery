# Day 6 — Disaster Simulation & Recovery

## Objective

Prove that the environment can recover after losing its EC2 compute instance.

This was the most important validation day.

## Disaster model

The original EC2 instance was intentionally terminated.

The project treated the instance as failed compute rather than treating the server itself as irreplaceable infrastructure.

## Recovery sequence

### 1. Record the disaster start time

The recovery script recorded the beginning of the recovery workflow.

### 2. Terminate the failed instance

The original EC2 instance was terminated intentionally.

### 3. Launch recovery compute

A new `t3.micro` instance was launched from the Golden AMI.

IMDSv2 remained enforced.

### 4. Restore persistent storage

The latest project snapshot was used to create a new gp3 EBS volume.

The new volume was created in the recovery instance's Availability Zone.

### 5. Attach the restored volume

The recovered volume was attached to the new EC2 instance.

### 6. Verify instance and volume state

AWS waiters were used to ensure:

- instance reached running state
- EBS volume became available
- volume became in-use
- EC2 status checks passed

### 7. Validate the recovered data

The project attempted SSM-based verification first.

The verification workflow mounted the restored volume and checked the recovery test file.

### 8. SSH fallback

Because the AWS Academy account did not consistently provide the required SSM instance-management configuration, the workflow included an SSH fallback.

The fallback mounted the volume and verified the same recovery data manually.

## Recovery architecture

```text
Failed EC2
    X
    │
    ├──────────────► Golden AMI
    │                     │
    │                     ▼
    │               New EC2 instance
    │
    └──────────────► EBS Snapshot
                          │
                          ▼
                    New EBS volume
                          │
                          ▼
                    Attach + mount
                          │
                          ▼
                    Verify test data
```

## Result

The recovery workflow recorded:

```text
RTO = 335 seconds
RTO = 5 minutes 35 seconds
```

This was measured as the **AWS-side recovery automation window**. When SSH fallback is required, the manual verification time should be considered separately.

## What this proves

The test demonstrated that the compute layer could be rebuilt from the Golden AMI while persistent data could be independently restored from an EBS snapshot.

That is the core disaster-recovery objective of the project.
