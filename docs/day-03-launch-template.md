# Day 3 — Launch Template & User Data

## Objective

Make Golden AMI-based provisioning repeatable.

## Launch Template

The Launch Template defined the core launch configuration:

- Golden AMI
- `t3.micro`
- Project security group
- IMDSv2 requirements
- User Data
- Project tags

## Why use a Launch Template?

Without a Launch Template, the AMI can still be reused, but the surrounding instance configuration has to be reconstructed manually.

The Launch Template turns the AMI into a repeatable provisioning workflow.

## User Data strategy

The project deliberately kept the Golden AMI generic enough to be reused while using User Data for boot-time application content.

The bootstrap process:

1. Enable Nginx.
2. Start Nginx.
3. Write the current test page.
4. Restart Nginx.

This demonstrates an important pattern:

```text
Stable machine baseline
        +
Boot-time configuration
        =
Reusable provisioning
```

## IMDSv2

The Launch Template also enforced:

```text
HttpTokens=required
```

This preserved the metadata hardening used in the initial EC2 configuration.

## Validation

A new instance was launched from the Launch Template and the User Data-generated page was checked through the instance's public IP.

## Engineering takeaway

The Golden AMI provides the reusable machine state; the Launch Template packages the operational launch configuration around that state.
