# Project Notes

This is a documentation-focused public version of the original 7-day AWS Golden AMI Pipeline project.

The original working directory contained executable Bash scripts, terminal recordings, runtime environment state, and a private SSH key. Those raw artifacts are intentionally excluded from this public version.

The documentation was derived from the actual project workflow and recorded results:

- Ubuntu 24.04 on EC2
- t3.micro
- IMDSv2 enforcement
- Golden AMI
- Launch Template + User Data
- 10 GB gp3 EBS volume
- EBS snapshot retention of latest 3
- Disaster simulation by EC2 termination
- Recovery instance from Golden AMI
- Volume restoration from snapshot
- SSM with SSH fallback
- measured AWS-side RTO: 335 seconds / 5m35s
- invalid RPO output intentionally not reported as a result
- AWS Academy IAM constraints documented as engineering limitations
