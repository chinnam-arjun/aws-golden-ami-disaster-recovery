#!/bin/bash
#
# ============================================================
# Day 5: Automated EBS Snapshot Lifecycle Management
# Project: Golden AMI Pipeline
# Author : Mallikarjun
#
# Objective:
#   - Create manual EBS snapshot
#   - Wait for completion
#   - Tag snapshot
#   - Verify snapshot
#   - List all project snapshots
#
# Part 2 will:
#   - Keep latest 3 snapshots
#   - Delete old snapshots
#   - Save resource IDs
# ============================================================

set -e

PROJECT_DIR="$HOME/golden-ami-pipeline"
ENV_FILE="$PROJECT_DIR/day1_resources.env"

echo "==========================================="
echo "Day 5 - EBS Snapshot Lifecycle Automation"
echo "==========================================="
echo ""

############################################################
# Load Environment
############################################################

echo "Loading saved resources..."
echo ""

if [ ! -f "$ENV_FILE" ]; then
    echo "ERROR: $ENV_FILE not found."
    echo "Run Day 1 - Day 4 scripts first."
    exit 1
fi

source "$ENV_FILE"

echo "Region      : $REGION"
echo "Volume ID   : $VOLUME_ID"
echo ""

if [ -z "$REGION" ] || [ -z "$VOLUME_ID" ]; then
    echo "ERROR: REGION or VOLUME_ID missing."
    exit 1
fi

############################################################
# Verify Volume
############################################################

echo "Step-I : Verifying EBS Volume..."
echo ""

VOLUME_STATE=$(
aws ec2 describe-volumes \
    --volume-ids "$VOLUME_ID" \
    --region "$REGION" \
    --query "Volumes[0].State" \
    --output text
)

if [ "$VOLUME_STATE" == "None" ] || [ -z "$VOLUME_STATE" ]; then
    echo "ERROR: Volume does not exist."
    exit 1
fi

echo "Volume State : $VOLUME_STATE"
echo ""

############################################################
# Create Snapshot
############################################################

echo "Step-II : Creating Manual Snapshot..."
echo ""

SNAPSHOT_NAME="golden-ami-day5-$(date +%Y%m%d-%H%M%S)"

MANUAL_SNAPSHOT_ID=$(
aws ec2 create-snapshot \
    --volume-id "$VOLUME_ID" \
    --description "Golden AMI Project - Day5 Manual Snapshot" \
    --tag-specifications "ResourceType=snapshot,Tags=[
        {Key=Name,Value=$SNAPSHOT_NAME},
        {Key=Project,Value=GoldenAMI},
        {Key=CreatedBy,Value=AWSCLI},
        {Key=Lifecycle,Value=Daily},
        {Key=Retention,Value=3}
    ]" \
    --region "$REGION" \
    --query "SnapshotId" \
    --output text
)

if [ -z "$MANUAL_SNAPSHOT_ID" ] || [ "$MANUAL_SNAPSHOT_ID" == "None" ]; then
    echo "ERROR: Snapshot creation failed."
    exit 1
fi

echo "Snapshot Requested : $MANUAL_SNAPSHOT_ID"
echo ""

############################################################
# Wait
############################################################

echo "Step-III : Waiting for Snapshot Completion..."
echo ""

aws ec2 wait snapshot-completed \
    --snapshot-ids "$MANUAL_SNAPSHOT_ID" \
    --region "$REGION"

echo "Snapshot Completed Successfully."
echo ""

############################################################
# Verify Snapshot
############################################################

echo "Step-IV : Verifying Snapshot..."
echo ""

aws ec2 describe-snapshots \
    --snapshot-ids "$MANUAL_SNAPSHOT_ID" \
    --region "$REGION" \
    --query "Snapshots[0].{
        SnapshotId:SnapshotId,
        State:State,
        VolumeId:VolumeId,
        VolumeSize:VolumeSize,
        Progress:Progress,
        StartTime:StartTime,
        Encrypted:Encrypted
    }" \
    --output table

echo ""

############################################################
# Additional Tags
############################################################

echo "Step-V : Applying Additional Tags..."
echo ""

aws ec2 create-tags \
    --resources "$MANUAL_SNAPSHOT_ID" \
    --region "$REGION" \
    --tags \
        Key=BackupType,Value=Manual \
        Key=Environment,Value=Lab

echo "Tags Applied Successfully."
echo ""

############################################################
# List Project Snapshots
############################################################

echo "Step-VI : Listing Project Snapshots..."
echo ""

aws ec2 describe-snapshots \
    --owner-ids self \
    --filters "Name=tag:Project,Values=GoldenAMI" \
    --region "$REGION" \
    --query "sort_by(Snapshots,&StartTime)[].{
        SnapshotId:SnapshotId,
        Name:Tags[?Key=='Name']|[0].Value,
        StartTime:StartTime,
        State:State
    }" \
    --output table

echo ""
echo "Snapshot creation completed successfully."
echo ""
echo "Proceeding to Snapshot Retention Management..."
echo ""



############################################################
# Snapshot Retention Policy
############################################################

echo "Step-VII : Applying Snapshot Retention Policy..."
echo ""

RETENTION_COUNT=3

echo "Keeping latest $RETENTION_COUNT snapshots."
echo ""

# Get snapshots sorted by StartTime (newest first)
SNAPSHOT_IDS=($(aws ec2 describe-snapshots \
    --owner-ids self \
    --filters "Name=tag:Project,Values=GoldenAMI" \
    --region "$REGION" \
    --query "reverse(sort_by(Snapshots,&StartTime))[].SnapshotId" \
    --output text))

TOTAL_SNAPSHOTS=${#SNAPSHOT_IDS[@]}

echo "Total Snapshots Found : $TOTAL_SNAPSHOTS"
echo ""

if [ "$TOTAL_SNAPSHOTS" -le "$RETENTION_COUNT" ]; then

    echo "Nothing to delete."
    echo "Snapshot count is within retention policy."

else

    echo "Snapshots to KEEP:"
    echo ""

    for ((i=0; i<RETENTION_COUNT; i++))
    do
        echo "  ${SNAPSHOT_IDS[$i]}"
    done

    echo ""
    echo "Deleting older snapshots..."
    echo ""

    for ((i=RETENTION_COUNT; i<TOTAL_SNAPSHOTS; i++))
    do

        OLD_SNAPSHOT=${SNAPSHOT_IDS[$i]}

        echo "Deleting $OLD_SNAPSHOT ..."

        aws ec2 delete-snapshot \
            --snapshot-id "$OLD_SNAPSHOT" \
            --region "$REGION"

        echo "Deleted."
        echo ""

    done

fi

############################################################
# Verify Remaining Snapshots
############################################################

echo "Step-VIII : Verifying Remaining Snapshots..."
echo ""

aws ec2 describe-snapshots \
    --owner-ids self \
    --filters "Name=tag:Project,Values=GoldenAMI" \
    --region "$REGION" \
    --query "reverse(sort_by(Snapshots,&StartTime))[].{
        SnapshotId:SnapshotId,
        Name:Tags[?Key=='Name']|[0].Value,
        State:State,
        StartTime:StartTime
    }" \
    --output table

echo ""

############################################################
# Save Resources
############################################################

echo "Step-IX : Saving Resources..."
echo ""

# Remove previous entries if they already exist
sed -i '/^MANUAL_SNAPSHOT_ID=/d' "$ENV_FILE"
sed -i '/^LATEST_SNAPSHOT_ID=/d' "$ENV_FILE"
sed -i '/^SNAPSHOT_RETENTION=/d' "$ENV_FILE"
sed -i '/^LAST_BACKUP_DATE=/d' "$ENV_FILE"

LATEST_SNAPSHOT_ID=$MANUAL_SNAPSHOT_ID

cat >> "$ENV_FILE" <<EOF

MANUAL_SNAPSHOT_ID=$MANUAL_SNAPSHOT_ID
LATEST_SNAPSHOT_ID=$LATEST_SNAPSHOT_ID
SNAPSHOT_RETENTION=$RETENTION_COUNT
LAST_BACKUP_DATE=$(date +"%Y-%m-%d_%H:%M:%S")

EOF

echo "Resources saved."
echo ""

############################################################
# Summary
############################################################

echo "==============================================="
echo "      DAY 5 COMPLETED SUCCESSFULLY"
echo "==============================================="
echo "Volume ID           : $VOLUME_ID"
echo "Manual Snapshot     : $MANUAL_SNAPSHOT_ID"
echo "Retention Policy    : Keep Latest $RETENTION_COUNT"
echo "Project             : GoldenAMI"
echo "Region              : $REGION"
echo "==============================================="
echo ""

echo "Current Snapshots:"
echo ""

aws ec2 describe-snapshots \
    --owner-ids self \
    --filters "Name=tag:Project,Values=GoldenAMI" \
    --region "$REGION" \
    --query "reverse(sort_by(Snapshots,&StartTime))[].{
        SnapshotId:SnapshotId,
        State:State,
        Created:StartTime
    }" \
    --output table

echo ""

echo "Snapshot lifecycle completed successfully."
echo "Environment updated:"
echo "  $ENV_FILE"
echo ""
echo "Next Step:"
echo "Restore a new EBS volume from the latest snapshot and verify the data."
echo ""
echo "==============================================="
