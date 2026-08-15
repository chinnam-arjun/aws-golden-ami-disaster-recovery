#!/bin/bash
#
# ============================================================
# Day 7
# Final Recovery Write-Up (RTO/RPO) + Full Resource Cleanup
# Project: Golden AMI Pipeline + Auto-Recovery Web App
# ============================================================

set -e

PROJECT_DIR="$HOME/golden-ami-pipeline"
ENV_FILE="$PROJECT_DIR/day1_resources.env"

echo "==============================================="
echo " Day 7 - Final Write-Up & Cleanup"
echo "==============================================="
echo ""

echo "Loading saved resources..."
echo ""

if [ ! -f "$ENV_FILE" ]; then
  echo "ERROR: $ENV_FILE not found. Run Day 1-6 scripts first."
  exit 1
fi

source "$ENV_FILE"

echo "All loaded resources:"
echo ""
cat "$ENV_FILE"
echo ""

############################################################
# Part 1: RTO/RPO Calculation
############################################################

echo "==============================================="
echo " Part 1: RTO / RPO Calculation"
echo "==============================================="
echo ""

echo "Step-I: Fetching real snapshot creation time"
echo ""

RECOVERY_SNAPSHOT_ID="${LATEST_SNAPSHOT_ID:-$MANUAL_SNAPSHOT_ID}"

if [ -z "$RECOVERY_SNAPSHOT_ID" ]; then
  echo "ERROR: No snapshot ID found in $ENV_FILE"
  exit 1
fi

SNAPSHOT_START_TIME_RAW=$(
aws ec2 describe-snapshots \
  --snapshot-ids $RECOVERY_SNAPSHOT_ID \
  --region $REGION \
  --query "Snapshots[0].StartTime" \
  --output text
)

if [ -z "$SNAPSHOT_START_TIME_RAW" ] || [ "$SNAPSHOT_START_TIME_RAW" == "None" ]; then
  echo "ERROR: Could not fetch snapshot start time. Exiting."
  exit 1
fi

echo "Snapshot created at : $SNAPSHOT_START_TIME_RAW"
echo "Disaster started at : $(date -d @$DISASTER_START_TIME 2>/dev/null || date -r $DISASTER_START_TIME)"
echo ""

# Convert snapshot timestamp (ISO 8601, e.g. 2026-06-19T05:41:12.000Z) to epoch
SNAPSHOT_EPOCH=$(date -d "$SNAPSHOT_START_TIME_RAW" +%s 2>/dev/null || date -j -f "%Y-%m-%dT%H:%M:%S" "${SNAPSHOT_START_TIME_RAW%%.*}" +%s 2>/dev/null)

if [ -z "$SNAPSHOT_EPOCH" ]; then
  echo "WARNING: Could not parse snapshot timestamp automatically."
  echo "Raw value: $SNAPSHOT_START_TIME_RAW"
  echo "RPO calculation skipped - report this manually in your write-up."
else
  RPO_SECONDS=$((DISASTER_START_TIME - SNAPSHOT_EPOCH))
  RPO_MINUTES=$((RPO_SECONDS / 60))
  RPO_HOURS=$((RPO_MINUTES / 60))
  RPO_REMAINING_MINUTES=$((RPO_MINUTES % 60))

  echo "Step-II: Calculating RPO (data loss window)"
  echo ""
  echo "RPO = time between last snapshot and disaster"
  echo "RPO = ${RPO_HOURS}h ${RPO_REMAINING_MINUTES}m (${RPO_SECONDS} seconds total)"
  echo ""
  echo "Meaning: if the disaster had happened a moment after the snapshot,"
  echo "any data written in this window would have been lost."
fi
echo ""

echo "Step-III: RTO (already recorded on Day 6)"
echo ""
echo "RTO = ${RTO_SECONDS:-unknown} seconds ($(( ${RTO_SECONDS:-0} / 60 ))m $(( ${RTO_SECONDS:-0} % 60 ))s)"
echo "Measured: disaster start -> recovered volume attached (AWS-side automation only)"
echo ""

############################################################
# Part 2: Architecture Summary
############################################################

echo "==============================================="
echo " Part 2: Architecture Summary"
echo "==============================================="
echo ""

cat << 'ARCH'
  EC2 (manual setup, Day 1)
        |
        v
  Golden AMI (Day 2) -------------------> reused for recovery
        |
        v
  Launch Template + User Data (Day 3)
        |
        v
  EBS Volume - gp3 (Day 4) --------------> data persistence layer
        |
        v
  Snapshot Lifecycle - manual + retention (Day 5)
        |
        v
  DISASTER SIMULATION (Day 6)
        |
        v
  Recovery: new instance from Golden AMI
            + new volume from snapshot
            + attached + verified
        |
        v
  RESULT: Day 4 test file intact after full rebuild
ARCH

echo ""

############################################################
# Part 3: Final Summary Report
############################################################

echo "==============================================="
echo " Part 3: Final Project Summary"
echo "==============================================="
echo ""

echo "Project        : Golden AMI Pipeline + Auto-Recovery Web App"
echo "Duration       : 7 days"
echo "Region         : $REGION"
echo ""
echo "Resources built across the week:"
echo "  - EC2 instance (manual config)        : $INSTANCE_ID (terminated Day 6)"
echo "  - Golden AMI                          : $GOLDEN_AMI_ID"
echo "  - Launch Template                     : ${LAUNCH_TEMPLATE_ID:-N/A}"
echo "  - EBS Volume (original)               : ${VOLUME_ID:-N/A}"
echo "  - Snapshot (manual)                   : $RECOVERY_SNAPSHOT_ID"
echo "  - Recovered instance (Day 6)          : ${RECOVERED_INSTANCE_ID:-N/A}"
echo "  - Restored volume (Day 6)             : ${RESTORED_VOLUME_ID:-N/A}"
echo "  - Security Group                      : $SG_ID"
echo "  - Key Pair                            : ${KEY_NAME:-N/A}"
echo ""
echo "Key metrics:"
echo "  RTO : ${RTO_SECONDS:-unknown}s"
echo "  RPO : ${RPO_SECONDS:-unknown}s (manual snapshot cadence)"
echo ""
echo "Lessons learned (account-level constraints):"
echo "  - SSM Quick Setup unavailable in this AWS Academy account"
echo "    (instance management role not configured at account level)"
echo "  - DLM blocked by IAM role creation restrictions"
echo "  - Both required engineering a fallback: SSH for SSM, custom"
echo "    Bash retention logic for DLM"
echo ""

############################################################
# Part 4: Resource Cleanup
############################################################

echo "==============================================="
echo " Part 4: Full Resource Cleanup"
echo "==============================================="
echo ""
echo "This will permanently delete ALL project resources:"
echo "  - Recovered instance : ${RECOVERED_INSTANCE_ID:-N/A}"
echo "  - Restored volume    : ${RESTORED_VOLUME_ID:-N/A}"
echo "  - Original volume    : ${VOLUME_ID:-N/A}"
echo "  - Snapshot            : $RECOVERY_SNAPSHOT_ID"
echo "  - Golden AMI          : $GOLDEN_AMI_ID"
echo "  - Launch Template     : ${LAUNCH_TEMPLATE_ID:-N/A}"
echo "  - Security Group      : $SG_ID"
echo "  - Key Pair (AWS-side) : ${KEY_NAME:-N/A}"
echo ""
read -p "Type 'yes' to proceed with full cleanup: " CLEANUP_CONFIRM

if [ "$CLEANUP_CONFIRM" != "yes" ]; then
  echo "Cleanup skipped. Resources remain active - remember to clean up manually"
  echo "to avoid ongoing charges."
  exit 0
fi

echo ""
echo "Step-I: Terminating any remaining instances"
echo ""

for IID in "$RECOVERED_INSTANCE_ID" "$LT_INSTANCE_ID"; do
  if [ -n "$IID" ]; then
    STATE=$(aws ec2 describe-instances --instance-ids $IID --region $REGION --query "Reservations[0].Instances[0].State.Name" --output text 2>/dev/null || echo "not-found")
    if [ "$STATE" != "terminated" ] && [ "$STATE" != "not-found" ]; then
      echo "Terminating instance: $IID"
      aws ec2 terminate-instances --instance-ids $IID --region $REGION >/dev/null
      aws ec2 wait instance-terminated --instance-ids $IID --region $REGION
      echo "Terminated: $IID"
    fi
  fi
done
echo ""

echo "Step-II: Deleting EBS volumes (after instance detachment)"
echo ""

for VID in "$RESTORED_VOLUME_ID" "$VOLUME_ID"; do
  if [ -n "$VID" ]; then
    VSTATE=$(aws ec2 describe-volumes --volume-ids $VID --region $REGION --query "Volumes[0].State" --output text 2>/dev/null || echo "not-found")
    if [ "$VSTATE" == "available" ]; then
      echo "Deleting volume: $VID"
      aws ec2 delete-volume --volume-id $VID --region $REGION
      echo "Deleted: $VID"
    elif [ "$VSTATE" == "in-use" ]; then
      echo "WARNING: Volume $VID still in-use, skipping (instance may not have fully terminated yet)"
    fi
  fi
done
echo ""

echo "Step-III: Deregistering Golden AMI"
echo ""

if [ -n "$GOLDEN_AMI_ID" ]; then
  aws ec2 deregister-image --image-id $GOLDEN_AMI_ID --region $REGION
  echo "Deregistered AMI: $GOLDEN_AMI_ID"
fi
echo ""

echo "Step-IV: Deleting snapshot"
echo ""

if [ -n "$RECOVERY_SNAPSHOT_ID" ]; then
  aws ec2 delete-snapshot --snapshot-id $RECOVERY_SNAPSHOT_ID --region $REGION
  echo "Deleted snapshot: $RECOVERY_SNAPSHOT_ID"
fi
echo ""

echo "Step-V: Deleting Launch Template"
echo ""

if [ -n "$LAUNCH_TEMPLATE_ID" ]; then
  aws ec2 delete-launch-template --launch-template-id $LAUNCH_TEMPLATE_ID --region $REGION
  echo "Deleted launch template: $LAUNCH_TEMPLATE_ID"
fi
echo ""

echo "Step-VI: Deleting Security Group"
echo ""

if [ -n "$SG_ID" ]; then
  if aws ec2 delete-security-group --group-id $SG_ID --region $REGION 2>/dev/null; then
    echo "Deleted security group: $SG_ID"
  else
    echo "WARNING: Could not delete security group (may still be referenced)."
    echo "Retry manually later: aws ec2 delete-security-group --group-id $SG_ID --region $REGION"
  fi
fi
echo ""

echo "Step-VII: Deleting Key Pair (AWS-side; local .pem file kept for reference)"
echo ""

if [ -n "$KEY_NAME" ]; then
  aws ec2 delete-key-pair --key-name $KEY_NAME --region $REGION
  echo "Deleted key pair: $KEY_NAME (local .pem file at $PROJECT_DIR/${KEY_NAME}.pem left intact)"
fi
echo ""

echo "==============================================="
echo "  DAY 7 COMPLETE - PROJECT FINISHED"
echo "==============================================="
echo ""
echo "All AWS resources cleaned up. Final metrics:"
echo "  RTO : ${RTO_SECONDS:-unknown}s"
echo "  RPO : ${RPO_SECONDS:-unknown}s"
echo ""
echo "Full env file preserved at: $ENV_FILE"
echo "(for your records / LinkedIn write-up reference)"
echo "==============================================="
