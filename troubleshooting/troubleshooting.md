# Troubleshooting & Engineering Scenarios

This project was executed in a constrained AWS Academy/Vocareum environment. Several issues were encountered and handled as part of the implementation.

---

## Scenario 1 — SSM was unavailable

### Symptom

The instance was not appearing as `Online` in Systems Manager.

### Investigation

The AWS Academy account did not provide the expected account-level Systems Manager instance-management configuration.

### Impact

The project could not depend entirely on:

```text
aws ssm start-session
aws ssm send-command
```

### Resolution

The recovery workflow:

1. Attempted SSM.
2. Waited for the instance to become available.
3. Fell back to SSH if SSM remained unavailable.

### Lesson

A recovery workflow should have an operational fallback when a management-plane dependency is unavailable.

---

## Scenario 2 — DLM could not be used

### Symptom

The preferred EBS Data Lifecycle Manager approach required IAM capabilities that were restricted in the AWS Academy account.

### Impact

The desired managed snapshot lifecycle could not be configured.

### Resolution

A custom AWS CLI/Bash retention mechanism was implemented.

The logic:

```text
Discover project snapshots
        ↓
Sort by creation time
        ↓
Keep newest 3
        ↓
Delete older snapshots
```

### Lesson

Infrastructure automation should distinguish between:

- what is architecturally preferred
- what the actual account permissions allow

---

## Scenario 3 — SSH fallback required a key pair

### Problem

SSM was not guaranteed, so SSH was required as a fallback verification mechanism.

### Resolution

The recovery workflow checked for a project key pair and created one when necessary.

The private key was stored locally with restricted permissions.

### Public repository rule

The private key must **never** be committed to GitHub.

The original project archive contained a `.pem` file, but it has intentionally been excluded from this public repository.

---

## Scenario 4 — RPO calculation produced an invalid value

### Symptom

The Day 7 output contained a negative RPO.

### Root cause

The disaster timestamp was not populated correctly during the recorded Day 7 run.

### Correct interpretation

The negative value is not a valid RPO.

The repository therefore does not publish it as a metric.

### Correct future approach

Record:

```text
snapshot_timestamp
disaster_timestamp
```

independently and calculate:

```text
RPO = disaster_timestamp - snapshot_timestamp
```

Only when both timestamps are valid.

### Lesson

Observability and metric definitions are part of engineering correctness. A measurement should not be reported merely because a script produced a number.

---

## Scenario 5 — Security group cleanup failed

### Symptom

The final cleanup reported that the security group could not be deleted because it was still referenced.

### Resolution

The cleanup script reported the exact AWS command needed for a later retry.

### Lesson

Cloud resource deletion has dependency ordering. Network resources often need to be cleaned only after all dependent resources have been removed.

---

## Scenario 6 — AMI recovery and data recovery are different problems

### Problem

A new instance can be launched successfully from an AMI while still losing mutable application data.

### Resolution

The project separated:

```text
Compute → Golden AMI
Data    → EBS + Snapshot
```

The recovery test then validated both paths independently.

### Lesson

A machine image is not automatically a complete disaster-recovery strategy.
