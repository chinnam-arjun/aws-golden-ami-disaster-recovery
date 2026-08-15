#!/bin/bash

set -e

PROJECT_DIR="$HOME/golden-ami-pipeline"
ENV_FILE="$PROJECT_DIR/day1_resources.env"

echo "Loading saved resources..."
echo

if [ ! -f "$ENV_FILE" ]; then
    echo "ERROR: $ENV_FILE not found"
    exit 1
fi

source "$ENV_FILE"

TARGET_INSTANCE_ID="${LT_INSTANCE_ID:-$INSTANCE_ID}"

echo "Target Instance : $TARGET_INSTANCE_ID"
echo "Region          : $REGION"
echo

if [ -z "$TARGET_INSTANCE_ID" ]; then
    echo "ERROR: Instance ID not found"
    exit 1
fi

echo "Getting Availability Zone..."

AZ=$(aws ec2 describe-instances \
    --instance-ids "$TARGET_INSTANCE_ID" \
    --region "$REGION" \
    --query "Reservations[0].Instances[0].Placement.AvailabilityZone" \
    --output text)

if [ -z "$AZ" ] || [ "$AZ" = "None" ]; then
    echo "ERROR: Could not determine Availability Zone"
    exit 1
fi

echo "AZ: $AZ"
echo

echo "Creating 10GB gp3 EBS Volume..."

VOLUME_ID=$(aws ec2 create-volume \
    --availability-zone "$AZ" \
    --size 10 \
    --volume-type gp3 \
    --region "$REGION" \
    --tag-specifications "ResourceType=volume,Tags=[{Key=Name,Value=golden-ami-day4-vol},{Key=Project,Value=GoldenAMI}]" \
    --query "VolumeId" \
    --output text)

echo "Volume Created: $VOLUME_ID"
echo

echo "Waiting for volume to become available..."

aws ec2 wait volume-available \
    --volume-ids "$VOLUME_ID" \
    --region "$REGION"

echo "Volume Available"
echo

echo "Attaching volume..."

aws ec2 attach-volume \
    --instance-id "$TARGET_INSTANCE_ID" \
    --volume-id "$VOLUME_ID" \
    --device /dev/sdf \
    --region "$REGION"

aws ec2 wait volume-in-use \
    --volume-ids "$VOLUME_ID" \
    --region "$REGION"

echo "Volume Attached"
echo

aws ec2 describe-volumes \
    --volume-ids "$VOLUME_ID" \
    --region "$REGION" \
    --query "Volumes[0].{VolumeId:VolumeId,State:State,Size:Size,Type:VolumeType,AZ:AvailabilityZone}" \
    --output table

echo
echo "Running mount commands through SSM..."
echo

COMMAND_ID=$(aws ssm send-command \
    --instance-ids "$TARGET_INSTANCE_ID" \
    --document-name "AWS-RunShellScript" \
    --parameters 'commands=[
        "DEVICE=$(lsblk -dpno NAME | grep -v nvme0n1 | tail -1)",
        "sudo mkfs.ext4 -F $DEVICE",
        "sudo mkdir -p /data",
        "sudo mount $DEVICE /data",
        "UUID=$(sudo blkid -s UUID -o value $DEVICE)",
        "echo UUID=$UUID /data ext4 defaults,nofail 0 2 | sudo tee -a /etc/fstab",
        "echo GoldenAMI-Day4 > /data/test.txt",
        "cat /data/test.txt",
        "df -h /data"
    ]' \
    --query "Command.CommandId" \
    --output text)

echo "SSM Command ID: $COMMAND_ID"
echo

echo "Saving resources..."

cat >> "$ENV_FILE" <<EOF

VOLUME_ID=$VOLUME_ID
VOLUME_AZ=$AZ
EOF

echo
echo "======================================="
echo "Day 4 Completed Successfully"
echo "======================================="
echo "Instance : $TARGET_INSTANCE_ID"
echo "Volume   : $VOLUME_ID"
echo "AZ       : $AZ"
echo "SSM Cmd  : $COMMAND_ID"
echo "======================================="

