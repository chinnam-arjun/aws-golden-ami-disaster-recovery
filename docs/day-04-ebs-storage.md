# Day 4 — Persistent EBS Storage

## Objective

Separate persistent application data from the compute layer.

## Storage design

A separate **10 GB gp3 EBS volume** was created in the same Availability Zone as the target EC2 instance.

The volume was then:

1. Created.
2. Waited on until available.
3. Attached to the EC2 instance.
4. Formatted as ext4.
5. Mounted at `/data`.
6. Added to `/etc/fstab` using its UUID.
7. Populated with test data.

## Why gp3?

gp3 is a general-purpose SSD volume type suitable for a small application workload and provides independent persistent block storage.

## Why separate the data?

The compute instance is replaceable.

The application data should survive:

- instance termination
- AMI replacement
- recovery instance creation

Therefore:

```text
EC2 / AMI = replaceable compute
EBS volume = persistent data
```

## Recovery test data

A test file was created on the mounted volume during Day 4.

That file became the recovery-validation artifact used during Day 6.

## Engineering takeaway

This separation is what makes the later disaster-recovery test meaningful. Rebuilding an instance from an AMI is not enough; the project must also prove that independently stored data can be restored.
