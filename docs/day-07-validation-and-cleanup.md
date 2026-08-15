# Day 7 — Validation, Metrics & Cleanup

## Objective

Consolidate the recovery results, document the architecture, review limitations, and clean up AWS resources.

## Final validation

The project recorded the following result:

| Metric | Result |
|---|---:|
| Project duration | 7 days |
| Recovery Time Objective (measured) | **335 seconds** |
| RTO in minutes | **5m 35s** |
| Snapshot retention | Latest 3 |
| Compute baseline | Golden AMI |
| Persistent data | gp3 EBS + snapshot |

## RTO definition used

The recorded RTO measures the AWS-side recovery workflow from the disaster start through the scripted recovery endpoint.

When SSM is unavailable and SSH verification is performed manually, that human verification time is **not included** in the 5m35s figure.

This distinction is important when presenting the project technically.

## RPO

The Day 7 script attempted to calculate RPO from the last snapshot timestamp and disaster timestamp.

However, the recorded disaster timestamp was not populated correctly in the final run, producing an invalid negative RPO.

Therefore this repository deliberately does **not** claim a numeric RPO.

The correct conceptual definition is:

```text
RPO = time between the latest valid recovery snapshot
      and the moment of disaster
```

A future run should record both timestamps independently and calculate the value from those two valid events.

## Cleanup

The final workflow removed project resources including:

- recovered instances
- project EBS volumes
- project snapshot
- Golden AMI
- Launch Template
- project key pair on AWS
- security group where possible

One security-group deletion attempt reported that the group was still referenced and required follow-up cleanup.

## Why cleanup matters

Cloud infrastructure experiments can continue generating cost after the actual experiment is complete.

A production-style workflow therefore includes resource lifecycle management as part of the project rather than treating cleanup as an optional afterthought.

## Final engineering lessons

1. Golden AMIs are useful for repeatable compute recovery.
2. Persistent data should have an independent backup path.
3. Launch Templates make AMI-based provisioning repeatable.
4. User Data is useful for environment-specific boot-time configuration.
5. Snapshot retention matters as much as snapshot creation.
6. AWS account permissions materially affect architecture choices.
7. Recovery metrics must have a precise start/end definition.
8. A failed metric is better documented honestly than replaced with an invented value.
