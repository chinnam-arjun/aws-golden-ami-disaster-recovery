# Day 1 — EC2 Foundation

## Objective

Build the baseline compute environment that will later become the Golden AMI.

## Environment

- AWS Academy / Vocareum account
- Region used during the project: `us-east-1`
- Ubuntu Server 24.04
- Instance type: `t3.micro`
- Default VPC
- Nginx web server
- IMDSv2 enforced

## Steps

### 1. Identify the default VPC

The initial automation discovered the default VPC instead of hard-coding a VPC ID.

### 2. Create a security group

The security group allowed:

- TCP/80 from the Internet for the test web application.
- TCP/22 only from the operator's current public IP for SSH fallback.

### 3. Select Ubuntu 24.04

The latest matching Ubuntu 24.04 server image available in the selected region was discovered through the AWS CLI.

### 4. Launch EC2

The baseline instance was launched as a `t3.micro`.

IMDSv2 was explicitly enforced:

```text
HttpEndpoint=enabled
HttpTokens=required
HttpPutResponseHopLimit=2
```

### 5. Bootstrap Nginx

User Data installed and started Nginx and created a simple test page.

## Why this baseline matters

The goal was not simply to launch an EC2 instance. The instance was intentionally prepared as a known, tested baseline that could later be captured as a reusable machine image.

## Validation

The public IP was used to verify that the Nginx page was reachable.

The baseline resource IDs were stored locally during the experiment so subsequent days could operate on the same resources.

## Engineering takeaway

A Golden AMI is only as useful as the state captured inside it. The first step therefore needs a reproducible and validated baseline.
