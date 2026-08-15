# Architecture

This directory contains the high-level architecture of the AWS Golden AMI
Pipeline and Disaster Recovery project.

## Architecture Overview

The architecture demonstrates a repeatable EC2 deployment and recovery
workflow built around:

- EC2
- Golden AMI
- Launch Template
- EBS
- EBS Snapshots
- Manual snapshot-based backup
- Disaster recovery validation

The design separates the **compute recovery artifact** from **persistent
application data**.

The Golden AMI provides a reusable baseline for compute instances, while
persistent data is stored on a dedicated EBS volume and protected through
snapshots.

## Architecture Diagram

![AWS Golden AMI Pipeline Architecture](./golden-ami-architecture.png)

## Workflow

```text
Baseline EC2
     │
     ├── Ubuntu 24.04
     ├── Nginx
     ├── IMDSv2
     └── Baseline configuration
             │
             ▼
        Golden AMI
             │
             ▼
      Launch Template
             │
             ▼
      New EC2 Instance
             │
             ├───────────────┐
             │               │
             ▼               ▼
      Root EBS Volume   Persistent EBS
                              │
                              ▼
                       EBS Snapshot
                              │
                              ▼
                    Disaster Recovery
                              │
                              ▼
                       Recovery Volume