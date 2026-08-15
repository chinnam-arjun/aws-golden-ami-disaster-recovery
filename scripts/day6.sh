#!/bin/bash
#
# ============================================================
# Day 6
# Disaster Recovery Automation
#
# Objective
#   • Simulate EC2 failure
#   • Recover using Golden AMI
#   • Restore EBS Snapshot
#   • Verify restored data using SSM (with SSH fallback)
#
# Author : Mallikarjun
# ============================================================

set -e

PROJECT_DIR="$HOME/golden-ami-pipeline"
ENV_FILE="$PROJECT_DIR/day1_resources.env"
KEY_NAME="golden-ami-key"
KEY_FILE="$PROJECT_DIR/${KEY_NAME}.pem"

echo "==============================================="
echo " Day 6 - Disaster Simulation & Recovery"
echo "==============================================="
echo ""

############################################################
# Load Environment
############################################################

echo "Loading saved resources..."
echo ""

if [ ! -f "$ENV_FILE" ]; then
    echo "ERROR: $ENV_FILE not found."
    echo "Run Day1-Day5 first."
    exit 1
fi

source "$ENV_FILE"

DISASTER_INSTANCE_ID="$INSTANCE_ID"
RECOVERY_SNAPSHOT_ID="${LATEST_SNAPSHOT_ID:-$MANUAL_SNAPSHOT_ID}"

echo "Instance to terminate : $DISASTER_INSTANCE_ID"
echo "Golden AMI            : $GOLDEN_AMI_ID"
echo "Snapshot              : $RECOVERY_SNAPSHOT_ID"
echo "Security Group        : $SG_ID"
echo "Region                : $REGION"
echo ""

if [ -z "$DISASTER_INSTANCE_ID" ] ||
   [ -z "$GOLDEN_AMI_ID" ] ||
   [ -z "$RECOVERY_SNAPSHOT_ID" ] ||
   [ -z "$SG_ID" ] ||
   [ -z "$REGION" ]; then

    echo "ERROR: Missing required variables."
    exit 1
fi

############################################################
# Ensure Key Pair Exists (for SSH fallback if SSM fails)
############################################################

echo "Checking for key pair: $KEY_NAME"
echo ""

if aws ec2 describe-key-pairs --key-names "$KEY_NAME" --region "$REGION" >/dev/null 2>&1; then
    echo "Key pair already exists in AWS: $KEY_NAME"
    if [ ! -f "$KEY_FILE" ]; then
        echo "WARNING: Key pair exists in AWS but local .pem file is missing at $KEY_FILE"
        echo "You will not be able to SSH unless you have the original .pem file saved elsewhere."
    fi
else
    echo "Key pair not found. Creating new key pair: $KEY_NAME"
    aws ec2 create-key-pair \
        --key-name "$KEY_NAME" \
        --region "$REGION" \
        --query "KeyMaterial" \
        --output text > "$KEY_FILE"
    chmod 400 "$KEY_FILE"
    echo "Key pair created and saved to: $KEY_FILE"
fi
echo ""

############################################################
# Record Disaster Start Time
############################################################

DISASTER_START_TIME=$(date +%s)

echo "Disaster Simulation Started"
echo "$(date)"
echo ""

############################################################
# Confirmation
############################################################

echo "==============================================="
echo " WARNING"
echo "==============================================="
echo ""

echo "The following EC2 instance will be TERMINATED."

echo ""

echo "$DISASTER_INSTANCE_ID"

echo ""

read -p "Type yes to continue : " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
    echo "Aborted."
    exit 0
fi

############################################################
# Simulate Disaster
############################################################

echo ""
echo "Step-I : Simulating Disaster"
echo ""

aws ec2 terminate-instances \
    --instance-ids "$DISASTER_INSTANCE_ID" \
    --region "$REGION" \
    >/dev/null

echo "Waiting for instance termination..."

aws ec2 wait instance-terminated \
    --instance-ids "$DISASTER_INSTANCE_ID" \
    --region "$REGION"

echo "Instance terminated successfully."
echo ""

############################################################
# Launch Recovery Instance (WITH key pair for SSH fallback)
############################################################

echo "Step-II : Launching Recovery Instance"
echo ""

RECOVERED_INSTANCE_ID=$(
aws ec2 run-instances \
    --image-id "$GOLDEN_AMI_ID" \
    --instance-type t3.micro \
    --security-group-ids "$SG_ID" \
    --key-name "$KEY_NAME" \
    --metadata-options \
        "HttpEndpoint=enabled,HttpTokens=required,HttpPutResponseHopLimit=2" \
    --tag-specifications \
        "ResourceType=instance,Tags=[
            {Key=Name,Value=golden-ami-day6-recovered},
            {Key=Project,Value=GoldenAMI}
        ]" \
    --region "$REGION" \
    --query "Instances[0].InstanceId" \
    --output text
)

echo "Recovery Instance : $RECOVERED_INSTANCE_ID"

echo ""

echo "Waiting for instance..."

aws ec2 wait instance-running \
    --instance-ids "$RECOVERED_INSTANCE_ID" \
    --region "$REGION"

echo "Recovery instance is running."
echo ""

############################################################
# Fetch Recovery Instance Details
############################################################

RECOVERED_AZ=$(
aws ec2 describe-instances \
    --instance-ids "$RECOVERED_INSTANCE_ID" \
    --region "$REGION" \
    --query "Reservations[0].Instances[0].Placement.AvailabilityZone" \
    --output text
)

RECOVERED_PUBLIC_IP=$(
aws ec2 describe-instances \
    --instance-ids "$RECOVERED_INSTANCE_ID" \
    --region "$REGION" \
    --query "Reservations[0].Instances[0].PublicIpAddress" \
    --output text
)

echo "Availability Zone : $RECOVERED_AZ"
echo "Public IP         : $RECOVERED_PUBLIC_IP"
echo ""

############################################################
# Restore Volume from Snapshot
############################################################

echo "Step-III : Restoring EBS Volume from Snapshot"
echo ""

RESTORED_VOLUME_ID=$(
aws ec2 create-volume \
    --availability-zone "$RECOVERED_AZ" \
    --snapshot-id "$RECOVERY_SNAPSHOT_ID" \
    --volume-type gp3 \
    --tag-specifications \
        "ResourceType=volume,Tags=[
            {Key=Name,Value=golden-ami-day6-restored-volume},
            {Key=Project,Value=GoldenAMI},
            {Key=CreatedBy,Value=AWSCLI},
            {Key=Purpose,Value=DisasterRecovery}
        ]" \
    --region "$REGION" \
    --query "VolumeId" \
    --output text
)

if [ -z "$RESTORED_VOLUME_ID" ] || [ "$RESTORED_VOLUME_ID" == "None" ]; then
    echo "ERROR: Failed to create volume from snapshot."
    exit 1
fi

echo "Restored Volume : $RESTORED_VOLUME_ID"
echo ""

############################################################
# Wait Until Volume Is Available
############################################################

echo "Waiting for restored volume..."

aws ec2 wait volume-available \
    --volume-ids "$RESTORED_VOLUME_ID" \
    --region "$REGION"

echo "Volume is available."
echo ""

############################################################
# Verify Restored Volume
############################################################

echo "Step-IV : Verifying Restored Volume"
echo ""

aws ec2 describe-volumes \
    --volume-ids "$RESTORED_VOLUME_ID" \
    --region "$REGION" \
    --query "Volumes[0].{
        VolumeId:VolumeId,
        State:State,
        Size:Size,
        Type:VolumeType,
        Snapshot:SnapshotId,
        AZ:AvailabilityZone
    }" \
    --output table

echo ""

############################################################
# Attach Volume
############################################################

echo "Step-V : Attaching Restored Volume"
echo ""

DEVICE_NAME="/dev/sdf"

aws ec2 attach-volume \
    --volume-id "$RESTORED_VOLUME_ID" \
    --instance-id "$RECOVERED_INSTANCE_ID" \
    --device "$DEVICE_NAME" \
    --region "$REGION"

echo "Attachment initiated."
echo ""

############################################################
# Wait Until Attached
############################################################

echo "Waiting for attachment..."

aws ec2 wait volume-in-use \
    --volume-ids "$RESTORED_VOLUME_ID" \
    --region "$REGION"

echo "Volume attached successfully."
echo ""

############################################################
# Verify Attachment
############################################################

echo "Step-VI : Verifying Attachment"
echo ""

aws ec2 describe-volumes \
    --volume-ids "$RESTORED_VOLUME_ID" \
    --region "$REGION" \
    --query "Volumes[0].Attachments[0].{
        InstanceId:InstanceId,
        Device:Device,
        State:State
    }" \
    --output table

echo ""

############################################################
# Wait for EC2 Status Checks
############################################################

echo "Waiting for EC2 status checks..."

aws ec2 wait instance-status-ok \
    --instance-ids "$RECOVERED_INSTANCE_ID" \
    --region "$REGION"

echo "Instance status checks passed."
echo ""

############################################################
# Attempt SSM Agent (with timeout, then SSH fallback)
############################################################

echo "Step-VII : Attempting Systems Manager Agent (with fallback)"
echo ""

MAX_ATTEMPTS=6
ATTEMPT=1
PING_STATUS=""
SSM_AVAILABLE=false

while [ $ATTEMPT -le $MAX_ATTEMPTS ]
do

    PING_STATUS=$(
    aws ssm describe-instance-information \
        --region "$REGION" \
        --filters "Key=InstanceIds,Values=$RECOVERED_INSTANCE_ID" \
        --query "InstanceInformationList[0].PingStatus" \
        --output text 2>/dev/null
    )

    if [ "$PING_STATUS" == "Online" ]; then
        echo "SSM Agent is Online."
        SSM_AVAILABLE=true
        break
    fi

    echo "Attempt $ATTEMPT/$MAX_ATTEMPTS : SSM not online yet..."
    sleep 10

    ATTEMPT=$((ATTEMPT+1))

done

if [ "$SSM_AVAILABLE" = false ]; then
    echo ""
    echo "SSM did not come online after $((MAX_ATTEMPTS * 10)) seconds."
    echo "This is expected in this AWS Academy account (Systems Manager's"
    echo "instance management role is not configured at the account level)."
    echo "Falling back to manual SSH verification."
fi
echo ""

############################################################
# Verification: SSM path OR SSH fallback path
############################################################

COMMAND_STATUS=""

if [ "$SSM_AVAILABLE" = true ]; then

    echo "Step-VIII : Mounting Restored Volume (via SSM)"
    echo ""

    COMMAND_ID=$(
    aws ssm send-command \
        --region "$REGION" \
        --instance-ids "$RECOVERED_INSTANCE_ID" \
        --document-name "AWS-RunShellScript" \
        --comment "Day6 Disaster Recovery Validation" \
        --parameters '{
            "commands":[
                "set -e",
                "echo ===== Available Disks =====",
                "lsblk",
                "",
                "DEVICE=$(lsblk -ndo NAME,TYPE | awk '\''$2==\"disk\"{print \"/dev/\"$1}'\'' | grep -v nvme0n1 | head -1)",
                "",
                "echo Restored Device : $DEVICE",
                "",
                "sudo mkdir -p /data",
                "",
                "sudo mount $DEVICE /data",
                "",
                "echo",
                "echo ===== Mounted Filesystem =====",
                "df -h /data",
                "",
                "echo",
                "echo ===== Files =====",
                "ls -lah /data",
                "",
                "echo",
                "echo ===== Verification =====",
                "cat /data/day4-test-file.txt",
                "",
                "echo",
                "echo ===== SUCCESS =====",
                "echo Disaster Recovery Verified Successfully."
            ]
        }' \
        --query "Command.CommandId" \
        --output text
    )

    echo "Command Submitted."
    echo "Command ID : $COMMAND_ID"
    echo ""

    echo "Waiting for command execution..."

    aws ssm wait command-executed \
        --command-id "$COMMAND_ID" \
        --instance-id "$RECOVERED_INSTANCE_ID" \
        --region "$REGION"

    echo ""

    COMMAND_STATUS=$(
    aws ssm get-command-invocation \
        --command-id "$COMMAND_ID" \
        --instance-id "$RECOVERED_INSTANCE_ID" \
        --query "Status" \
        --output text \
        --region "$REGION"
    )

    echo "Command Status : $COMMAND_STATUS"
    echo ""

    if [ "$COMMAND_STATUS" != "Success" ]; then

        echo "ERROR: Recovery verification failed."

        aws ssm get-command-invocation \
            --command-id "$COMMAND_ID" \
            --instance-id "$RECOVERED_INSTANCE_ID" \
            --query "StandardErrorContent" \
            --output text \
            --region "$REGION"

        exit 1

    fi

    echo "Step-IX : Recovery Verification Output"
    echo ""

    aws ssm get-command-invocation \
        --command-id "$COMMAND_ID" \
        --instance-id "$RECOVERED_INSTANCE_ID" \
        --query "StandardOutputContent" \
        --output text \
        --region "$REGION"

    echo ""
    echo "Filesystem restored successfully."
    echo "Data verification completed via SSM."
    echo ""

else

    echo "Step-VIII : Manual SSH Verification Required"
    echo ""
    echo "SSM is unavailable in this account. Connect manually with:"
    echo ""
    echo "  ssh -i $KEY_FILE ubuntu@$RECOVERED_PUBLIC_IP"
    echo ""
    echo "Then run the following on the instance:"
    echo ""
    cat << 'REMOTECMD'
echo ===== Available Disks =====
lsblk

DEVICE=$(lsblk -ndo NAME,TYPE | awk '$2=="disk"{print "/dev/"$1}' | grep -v nvme0n1 | head -1)
echo "Restored Device : $DEVICE"

sudo mkdir -p /data
sudo mount $DEVICE /data

echo
echo ===== Mounted Filesystem =====
df -h /data

echo
echo ===== Files =====
ls -lah /data

echo
echo ===== Verification =====
cat /data/day4-test-file.txt

echo
echo ===== SUCCESS =====
echo "If the Day 4 message printed above, recovery is verified."
REMOTECMD
    echo ""
    echo "Note: SSH on port 22 must be open in your security group for"
    echo "your current IP. Check with:"
    echo "  curl -s https://checkip.amazonaws.com"
    echo ""
    COMMAND_STATUS="ManualSSHRequired"

fi

############################################################
# Calculate Recovery Time
############################################################

RECOVERY_END_TIME=$(date +%s)

RTO_SECONDS=$((RECOVERY_END_TIME - DISASTER_START_TIME))
RTO_MINUTES=$((RTO_SECONDS / 60))
RTO_REMAINING_SECONDS=$((RTO_SECONDS % 60))

echo ""
echo "Step-X : Calculating Recovery Time"
echo ""

echo "Disaster Start : $(date -d @$DISASTER_START_TIME 2>/dev/null || date -r $DISASTER_START_TIME)"
echo "Recovery End   : $(date -d @$RECOVERY_END_TIME 2>/dev/null || date -r $RECOVERY_END_TIME)"
echo ""

echo "Recovery Time Objective (RTO) - AWS-side automation only"
echo "-----------------------------------------"
echo "${RTO_MINUTES} minute(s) ${RTO_REMAINING_SECONDS} second(s)"
if [ "$COMMAND_STATUS" == "ManualSSHRequired" ]; then
    echo "(Add manual SSH verification time on top for true end-to-end RTO)"
fi
echo ""

############################################################
# Save Resources
############################################################

echo "Step-XI : Saving Resources"
echo ""

if grep -q "^RECOVERED_INSTANCE_ID=" "$ENV_FILE"; then
    sed -i "/^RECOVERED_INSTANCE_ID=/d" "$ENV_FILE"
fi

if grep -q "^RESTORED_VOLUME_ID=" "$ENV_FILE"; then
    sed -i "/^RESTORED_VOLUME_ID=/d" "$ENV_FILE"
fi

if grep -q "^RECOVERED_PUBLIC_IP=" "$ENV_FILE"; then
    sed -i "/^RECOVERED_PUBLIC_IP=/d" "$ENV_FILE"
fi

if grep -q "^RTO_SECONDS=" "$ENV_FILE"; then
    sed -i "/^RTO_SECONDS=/d" "$ENV_FILE"
fi

if grep -q "^KEY_NAME=" "$ENV_FILE"; then
    sed -i "/^KEY_NAME=/d" "$ENV_FILE"
fi

cat >> "$ENV_FILE" <<EOF
RECOVERED_INSTANCE_ID=$RECOVERED_INSTANCE_ID
RESTORED_VOLUME_ID=$RESTORED_VOLUME_ID
RECOVERED_PUBLIC_IP=$RECOVERED_PUBLIC_IP
RTO_SECONDS=$RTO_SECONDS
KEY_NAME=$KEY_NAME
EOF

echo "Resources saved successfully."
echo ""

############################################################
# Recovery Validation
############################################################

echo "Step-XII : Recovery Validation"
echo ""

echo "Verifying recovered instance..."

aws ec2 describe-instances \
    --instance-ids "$RECOVERED_INSTANCE_ID" \
    --region "$REGION" \
    --query "Reservations[0].Instances[0].{
        InstanceId:InstanceId,
        State:State.Name,
        PublicIP:PublicIpAddress,
        PrivateIP:PrivateIpAddress,
        AMI:ImageId
    }" \
    --output table

echo ""

echo "Verifying restored volume..."

aws ec2 describe-volumes \
    --volume-ids "$RESTORED_VOLUME_ID" \
    --region "$REGION" \
    --query "Volumes[0].{
        VolumeId:VolumeId,
        State:State,
        Size:Size,
        Snapshot:SnapshotId
    }" \
    --output table

echo ""

############################################################
# Final Summary
############################################################

echo "=============================================================="
echo "            DAY 6 COMPLETED SUCCESSFULLY"
echo "=============================================================="
echo ""

echo "Disaster Simulation"
echo "------------------------------"
echo "Original Instance : $DISASTER_INSTANCE_ID"
echo "Status            : Terminated"

echo ""

echo "Recovery Resources"
echo "------------------------------"
echo "Recovered Instance : $RECOVERED_INSTANCE_ID"
echo "Golden AMI         : $GOLDEN_AMI_ID"
echo "Restored Snapshot  : $RECOVERY_SNAPSHOT_ID"
echo "Restored Volume    : $RESTORED_VOLUME_ID"
echo "Key Pair           : $KEY_NAME"

echo ""

echo "Recovery Metrics"
echo "------------------------------"
echo "RTO : ${RTO_MINUTES}m ${RTO_REMAINING_SECONDS}s"

echo ""

echo "Recovery Verification"
echo "------------------------------"
echo "✔ Recovery Instance Running"
echo "✔ Restored Volume Attached"
if [ "$SSM_AVAILABLE" = true ]; then
    echo "✔ Filesystem Mounted (via SSM)"
    echo "✔ Day4 Test File Verified (via SSM)"
    echo "✔ SSM Automation Successful"
else
    echo "⚠ Filesystem Mount/Verify : Manual SSH required (see Step VIII above)"
    echo "⚠ SSM unavailable in this account - SSH fallback used"
fi

echo ""

echo "Environment Updated"
echo "------------------------------"
echo "$ENV_FILE"

echo ""

echo "Next Step"
echo "------------------------------"
echo "Day 7 - Infrastructure Cleanup & Cost Optimization"

echo ""
echo "=============================================================="
