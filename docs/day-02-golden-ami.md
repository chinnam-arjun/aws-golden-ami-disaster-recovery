# Day 2 — Golden AMI Creation

## Objective

Convert the validated Day 1 EC2 configuration into a reusable Golden AMI.

## Process

1. Load the Day 1 instance information.
2. Stop the instance.
3. Create an AMI from the configured EC2 instance.
4. Wait until the AMI reaches `available`.
5. Inspect the AMI metadata.
6. Launch a test instance from the new AMI.
7. Verify that Nginx is already available on the new instance.

## Why stop the instance first?

Stopping the instance provides a cleaner point-in-time state for the image creation process and avoids capturing a system while it is actively changing.

## Golden AMI contents

The resulting image represented the tested baseline, including:

- Ubuntu 24.04 base system
- Nginx installation
- Baseline web configuration
- Tested machine state

## Validation

A new `t3.micro` instance was launched directly from the Golden AMI.

The test demonstrated the intended property:

> A new EC2 instance could be created from the image without repeating the original Nginx installation manually.

## Design principle

The Golden AMI becomes the **compute recovery artifact**.

It should not be treated as the primary backup for mutable application data. That is why persistent data was separated onto EBS in Day 4.
