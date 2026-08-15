# AWS Golden AMI Pipeline & Disaster Recovery

> A 7-day AWS infrastructure project focused on building a repeatable EC2 deployment workflow using Golden AMIs, Launch Templates, persistent EBS storage, snapshot-based backup, and disaster recovery validation.

![AWS](https://img.shields.io/badge/AWS-Cloud-orange)
![EC2](https://img.shields.io/badge/Amazon-EC2-blue)
![Ubuntu](https://img.shields.io/badge/Ubuntu-24.04-E95420)
![EBS](https://img.shields.io/badge/AWS-EBS-purple)
![AMI](https://img.shields.io/badge/AWS-Golden%20AMI-red)
![Shell](https://img.shields.io/badge/Automation-Bash-green)

---

## 📌 Project Overview

This project demonstrates how a configured EC2 server can be transformed into a reusable **Golden AMI** and used as the foundation for repeatable server deployment and disaster recovery.

The project was implemented over **7 days**, starting from EC2 infrastructure provisioning and server configuration, followed by Golden AMI creation, Launch Template configuration, persistent EBS storage, snapshot lifecycle management, disaster simulation, recovery, validation, and cleanup.

The primary goal was not simply to create an AMI, but to understand and validate the complete lifecycle:

```text
EC2 Configuration
       ↓
Golden AMI
       ↓
Launch Template
       ↓
Repeatable EC2 Deployment
       ↓
Persistent EBS Storage
       ↓
EBS Snapshots
       ↓
Disaster Simulation
       ↓
Recovery
       ↓
Validation
```

## 🎯 Project Objectives

- Provision and configure an Ubuntu 24.04 EC2 instance.
- Establish a reusable server baseline.
- Configure Nginx and validate the server.
- Enforce EC2 Instance Metadata Service Version 2 (IMDSv2).
- Create a Golden AMI from the configured instance.
- Use the Golden AMI through an EC2 Launch Template.
- Separate compute configuration from persistent application data.
- Configure a persistent gp3 EBS volume.
- Implement EBS snapshot-based backup.
- Maintain a latest-3 snapshot retention strategy.
- Simulate infrastructure failure.
- Restore the server using the Golden AMI.
- Restore persistent data using EBS snapshots.
- Measure the actual recovery time.
- Document AWS Academy/IAM limitations encountered during implementation.

## 🏗️ Architecture

The architecture separates immutable server configuration from persistent application data.

<!--
  Add your architecture diagram to architecture/architecture.png before uncommenting the line below.
  ![Architecture Diagram](architecture/architecture.png)
-->

### High-Level Architecture

**Core Architecture**

```text
                        AWS
                         │
                         ▼
                ┌─────────────────┐
                │   EC2 Instance  │
                │   Ubuntu 24.04  │
                │      Nginx      │
                │     IMDSv2      │
                └────────┬────────┘
                         │
                    Create AMI
                         │
                         ▼
                ┌─────────────────┐
                │   Golden AMI    │
                │ Server Baseline │
                └────────┬────────┘
                         │
                         ▼
                ┌─────────────────┐
                │ Launch Template │
                └────────┬────────┘
                         │
                         ▼
                ┌─────────────────┐
                │ Replacement EC2 │
                │    Instance     │
                └─────────────────┘
```

**Persistent Application Data**

```text
             ┌──────────────┐
             │   EBS gp3    │
             │   Volume     │
             └──────┬───────┘
                    │
                 Snapshot
                    │
                    ▼
          ┌────────────────────┐
          │ EBS Snapshots      │
          │ Latest 3 Retained  │
          └─────────┬──────────┘
                    │
              Disaster Recovery
                    │
                    ▼
          Restore EBS Volume
                    │
                    ▼
          Attach to EC2 Instance
```

## ☁️ AWS Services & Technologies

| Technology          | Purpose                                       |
| ------------------- | --------------------------------------------- |
| Amazon EC2          | Compute infrastructure                        |
| Amazon AMI          | Reusable server image                         |
| Launch Template     | Repeatable EC2 deployment                     |
| Amazon EBS          | Persistent block storage                      |
| EBS Snapshots       | Data backup and recovery                      |
| AWS IAM             | Access control and permissions                |
| AWS Systems Manager | Instance management / SSM access              |
| AWS DLM             | Snapshot lifecycle management where available |
| Amazon S3           | AWS infrastructure/service integration        |
| CloudWatch          | AWS monitoring concepts                       |
| Ubuntu 24.04        | Server operating system                       |
| Nginx               | Web server used for baseline validation       |
| AWS CLI             | Infrastructure provisioning and management    |
| Bash                | Automation and operational scripts            |

## 🔥 Why Golden AMI?

A traditional server deployment often requires configuring every new server manually.

```text
New EC2
   ↓
Install packages
   ↓
Configure services
   ↓
Apply security settings
   ↓
Configure application
   ↓
Repeat for every server
```

This introduces:

- Configuration drift
- Manual effort
- Inconsistent environments
- Longer provisioning time
- More complicated recovery

A Golden AMI provides a reusable server baseline:

```text
Configure Server Once
        ↓
   Golden AMI
        ↓
  Launch Template
        ↓
Repeatable Deployment
```

This allows new EC2 instances to start from a known configuration instead of rebuilding the server manually.

## 🧱 Immutable Infrastructure Approach

The project follows an immutable infrastructure-oriented approach for the server configuration.

Instead of repeatedly modifying production servers, a known-good server configuration is captured into a Golden AMI.

When a replacement server is required:

```text
Golden AMI
    ↓
Launch Template
    ↓
New EC2 Instance
```

The original server configuration is therefore treated as a reusable artifact.

Persistent data is handled separately through EBS.

```text
Compute Configuration
        │
        ▼
    Golden AMI


Persistent Data
        │
        ▼
   EBS + Snapshots
```

This separation is important for disaster recovery because rebuilding compute infrastructure should not require rebuilding persistent data from scratch.

## 📅 7-Day Implementation

The project was implemented as a structured 7-day workflow.

| Day   | Focus                | Outcome                                            |
| ----- | -------------------- | -------------------------------------------------- |
| Day 1 | EC2 Foundation       | Ubuntu EC2 baseline established                    |
| Day 2 | Golden AMI           | Reusable server image created                      |
| Day 3 | Launch Template      | Repeatable EC2 deployment configured               |
| Day 4 | EBS Storage          | Persistent gp3 storage configured                  |
| Day 5 | Snapshot Lifecycle   | Snapshot backup and retention workflow implemented |
| Day 6 | Disaster Recovery    | Failure simulation and recovery performed          |
| Day 7 | Validation & Cleanup | Recovery validated and resources cleaned up        |

Detailed implementation notes are available here:

- [Day 1 — EC2 Foundation](docs/day1-ec2-foundation.md)
- [Day 2 — Golden AMI](docs/day2-golden-ami.md)
- [Day 3 — Launch Template](docs/day3-launch-template.md)
- [Day 4 — EBS Storage](docs/day4-ebs-storage.md)
- [Day 5 — Snapshot Lifecycle](docs/day5-snapshot-lifecycle.md)
- [Day 6 — Disaster Recovery](docs/day6-disaster-recovery.md)
- [Day 7 — Validation & Cleanup](docs/day7-validation-cleanup.md)

## 🔐 Security Considerations

Security was considered throughout the infrastructure workflow.

**EC2 Metadata Security**

The EC2 instance was configured with IMDSv2 rather than relying on unrestricted metadata access.

**Repository Security**

Sensitive infrastructure files are intentionally excluded from this public repository.

Examples include:

```text
*.pem
*.key
credentials
.aws/
*.env
```

No AWS access keys, secret keys, or private SSH keys should be committed to this repository.

**Access Control**

EC2 access was controlled using AWS security groups and the available IAM permissions within the AWS Academy environment.

## 💾 Backup & Recovery Strategy

The project treats compute configuration and persistent data as two separate recovery concerns.

**Compute Recovery**

```text
Golden AMI
    ↓
Launch Template
    ↓
Replacement EC2
```

**Data Recovery**

```text
EBS Volume
    ↓
EBS Snapshot
    ↓
Restore Snapshot
    ↓
New EBS Volume
    ↓
Attach to Replacement EC2
```

This allows the infrastructure to be reconstructed while preserving persistent data independently from the EC2 instance lifecycle.

## 🚨 Disaster Recovery

A controlled failure scenario was performed to validate the recovery workflow.

**Recovery Process**

```text
Infrastructure Failure
          ↓
Identify Failed Instance
          ↓
Launch Replacement EC2
          ↓
Use Golden AMI
          ↓
Restore Persistent EBS Data
          ↓
Attach Restored Volume
          ↓
Start / Validate Services
          ↓
Recovery Complete
```

The purpose of this exercise was to validate the recovery process through an actual recovery operation rather than assuming that the architecture would work theoretically.

## ⏱️ Recovery Result

**Measured RTO**

```text
5 minutes 35 seconds
```

The recovery time was measured during the disaster recovery exercise.

`RTO = 5 minutes 35 seconds`

This represents the measured recovery duration achieved during the project environment and should not be interpreted as a production SLA.

Recovery performance depends on factors such as AMI readiness, EBS snapshot state, instance startup time, network configuration, IAM permissions, and the AWS environment.

## 🧪 Validation

The recovery process was validated by checking:

- EC2 instance availability
- Server accessibility
- Nginx availability
- Golden AMI deployment
- EBS volume restoration
- Volume attachment
- Persistent data availability
- Recovery workflow completion

The project also included infrastructure cleanup after validation to avoid unnecessary resource consumption.

## 🛠️ Challenges & Troubleshooting

The implementation involved several real-world cloud troubleshooting scenarios.

**1. SSM TargetNotConnected**

The EC2 instance could not immediately establish an AWS Systems Manager session.

The issue highlighted the dependencies required for SSM-based instance management.

A fallback SSH-based access path was used where appropriate.

**2. Session Manager Plugin**

CLI-based SSM access required the Session Manager Plugin to be available in the local environment.

The issue demonstrated that AWS Systems Manager connectivity depends on both:

```text
AWS Configuration
        +
EC2 Configuration
        +
IAM Permissions
        +
Local Client Configuration
```

**3. AWS Academy IAM Restrictions**

The project was performed in an AWS Academy environment with restricted IAM permissions.

Some production-style AWS operations were therefore unavailable or restricted.

For example, certain lifecycle-management operations could not be implemented exactly as they would be in a fully privileged AWS account.

The project adapted by using available AWS CLI mechanisms while documenting the difference between the intended production architecture and the available lab environment.

**4. Snapshot Lifecycle Constraints**

The intended snapshot lifecycle involved retaining the latest three snapshots.

Where automated lifecycle management was restricted, equivalent snapshot management was implemented using the available AWS mechanisms.

More details are available in:

- [Detailed Troubleshooting](docs/troubleshooting.md)

## 🏭 Production Considerations

This project was implemented in an AWS Academy environment, so some production-level IAM and AWS service capabilities were restricted.

In a production implementation, the architecture could be extended with:

- IAM least-privilege roles
- AWS Systems Manager
- DLM lifecycle policies
- CloudWatch monitoring
- EventBridge automation
- Terraform or CloudFormation
- CI/CD integration
- Automated AMI creation
- Automated snapshot lifecycle policies
- Automated disaster recovery testing
- Multi-AZ architecture
- Load balancing
- Route 53
- Centralized logging and alerting

The current repository focuses on demonstrating the underlying infrastructure and recovery concepts rather than claiming production-grade automation.

## 📸 Evidence

Selected implementation evidence is maintained separately to keep the repository clean.

The evidence includes key stages such as:

- EC2 baseline
- Golden AMI creation
- Launch Template
- EBS storage
- Snapshot management
- Disaster recovery
- Recovery validation

See: [evidence/README.md](evidence/README.md)

## 📚 Documentation

**Implementation**

- [Day 1 — EC2 Foundation](docs/day1-ec2-foundation.md)
- [Day 2 — Golden AMI](docs/day2-golden-ami.md)
- [Day 3 — Launch Template](docs/day3-launch-template.md)
- [Day 4 — EBS Storage](docs/day4-ebs-storage.md)
- [Day 5 — Snapshot Lifecycle](docs/day5-snapshot-lifecycle.md)
- [Day 6 — Disaster Recovery](docs/day6-disaster-recovery.md)
- [Day 7 — Validation & Cleanup](docs/day7-validation-cleanup.md)

**Additional Documentation**

- [Architecture](docs/architecture.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Public Repository Checklist](docs/public-repo-checklist.md)

## 🧠 Key Learnings

Through this project, I gained practical experience with:

- EC2 lifecycle management
- AMI creation and deployment
- Immutable infrastructure concepts
- Launch Templates
- EBS volumes
- EBS snapshots
- Backup and recovery strategies
- Disaster recovery validation
- RTO measurement
- IMDSv2
- AWS CLI automation
- IAM limitations
- Systems Manager troubleshooting
- Linux server administration
- Nginx configuration
- Cloud infrastructure cleanup

One of the most important lessons was that disaster recovery should be tested, not merely designed.

A recovery architecture may look correct on paper, but an actual recovery exercise exposes issues involving permissions, connectivity, storage restoration, startup time, and operational dependencies.

## 🚀 Future Improvements

Possible future iterations of this project include:

```text
Current
  │
  ├── EC2
  ├── Golden AMI
  ├── Launch Template
  ├── EBS
  ├── Snapshots
  └── Manual DR Validation
          │
          ▼
Future
  │
  ├── Terraform
  ├── Automated AMI Pipeline
  ├── CI/CD
  ├── EventBridge
  ├── CloudWatch Alerts
  ├── Automated Snapshot Lifecycle
  ├── Multi-AZ Deployment
  └── Automated DR Testing
```

## 📊 Project at a Glance

| Category           | Details                      |
| ------------------ | ---------------------------- |
| Duration           | 7 Days                       |
| Cloud Provider     | AWS                          |
| Compute            | Amazon EC2                   |
| Operating System   | Ubuntu 24.04                 |
| Web Server         | Nginx                        |
| Image Strategy     | Golden AMI                   |
| Metadata Security  | IMDSv2                       |
| Deployment         | EC2 Launch Template          |
| Persistent Storage | EBS gp3                      |
| Backup             | EBS Snapshots                |
| Recovery           | Golden AMI + EBS Restoration |
| Automation         | AWS CLI + Bash               |
| Measured RTO       | 5m 35s                       |
| Environment        | AWS Academy                  |

## 👨‍💻 Author

**Chinnam Mallikarjuna Rao**

B.Tech — Computer Science & Engineering

Interested in:

- Cloud Engineering
- DevOps
- Full-Stack Development
- AI/LLM Applications
- Infrastructure Automation

---
