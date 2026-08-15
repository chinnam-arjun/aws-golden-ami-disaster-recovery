# Day 1 — EC2 Foundation

## Objective

Establish a reproducible and validated EC2 baseline that will serve as the foundation for the Golden AMI pipeline.

The objective was not simply to launch an EC2 instance, but to create a known-good compute environment with:

- A controlled security boundary
- IMDSv2 enforcement
- Ubuntu Server 24.04
- Nginx as the baseline application
- CLI-driven resource discovery
- Basic application validation

This instance becomes the source environment that will eventually be converted into the Golden AMI.

---

## Environment

| Component | Configuration |
|---|---|
| Cloud Provider | AWS |
| Account | AWS Academy / Vocareum |
| Region | `us-east-1` |
| OS | Ubuntu Server 24.04 LTS |
| Instance Type | `t3.micro` |
| Network | Default VPC |
| Web Server | Nginx |
| Metadata Service | IMDSv2 required |
| Provisioning | AWS CLI + User Data |

---

## Architecture

```text
                         Internet
                            |
                            | HTTP :80
                            v
                    +---------------+
                    | Security Group|
                    +---------------+
                       |          |
                    TCP/80     TCP/22
                       |          |
                       v          v
                +----------------------+
                |      EC2 Instance    |
                | Ubuntu Server 24.04  |
                |                      |
                |       Nginx          |
                |        :80           |
                +----------------------+
                         |
                         |
                    IMDSv2 Only