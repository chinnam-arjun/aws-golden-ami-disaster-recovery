# Evidence & Implementation Record

This project was implemented over seven days using AWS CLI-driven workflows and hands-on infrastructure validation.

The GIF recordings below provide a visual implementation record of the major stages of the project. They are included as supporting evidence of the actual infrastructure work performed during each phase.

> The GIFs are intended to demonstrate the implementation process and validation steps. They are not a replacement for the detailed technical documentation provided in each day's README.

---

## Day 1 — EC2 Foundation

Demonstrates the creation and configuration of the baseline EC2 environment, including:

- Default VPC discovery
- Security group configuration
- Ubuntu 24.04 EC2 launch
- IMDSv2 enforcement
- Nginx installation
- Initial web-server validation

**Evidence:**  
`/evidence/day1.gif`

---

## Day 2 — Golden AMI Creation

Demonstrates the process of converting the validated EC2 instance into a reusable Golden AMI, including:

- Source instance preparation
- Instance stop
- AMI creation
- AMI state validation
- Launching a test instance from the Golden AMI
- Nginx validation on the new instance

**Evidence:**  
`/evidence/day2-succeed.gif`

---

## Day 3 — Launch Template & Standardized Provisioning

Demonstrates the use of the Golden AMI with a Launch Template to standardize EC2 instance provisioning.

The evidence covers:

- Launch Template creation
- Golden AMI integration
- Instance configuration
- Launching an instance from the template
- Validation of the resulting EC2 instance

**Evidence:**  
`/evidence/day3.gif`

---

## Day 4 — Persistent EBS Storage & Backup

Demonstrates the separation of compute from persistent application data.

The evidence covers:

- EBS volume creation
- Volume attachment
- Filesystem preparation
- Volume mounting
- Persistent data validation
- Snapshot creation / backup workflow

**Evidence:**  
`/evidence/day4.gif`

---

## Day 5 — Recovery Automation

Demonstrates the recovery workflow developed for rebuilding the EC2 environment from the previously created infrastructure artifacts.

The evidence covers:

- Recovery workflow execution
- Resource recreation
- Golden AMI usage
- Persistent storage recovery
- Application validation

**Evidence:**  
`/evidence/day5.gif`

---

## Day 6 — Disaster Recovery Validation

Demonstrates the simulated failure and subsequent recovery process.

The evidence covers:

- Failure/disaster simulation
- Recovery initiation
- EC2 reconstruction
- Storage recovery
- Application restoration
- Recovery validation

**Evidence:**  
`/evidence/day6.gif`

---

## Day 7 — Final Validation & RTO Measurement

Demonstrates the final end-to-end disaster recovery validation.

The evidence covers:

- Recovery workflow execution
- Infrastructure restoration
- Application availability verification
- Final validation
- Recovery time measurement

The measured Recovery Time Objective (RTO) during the project was approximately:

```text
5 minutes 35 seconds
```

**Evidence:**  
`/evidence/day7.gif`

---
