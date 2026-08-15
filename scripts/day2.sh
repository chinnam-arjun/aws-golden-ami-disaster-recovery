#!/bin/bash
#
set -e
PROJECT_DIR="$HOME/golden-ami-pipeline"
ENV_FILE="$PROJECT_DIR/day1_resources.env"
echo "Loading Day 1 resources..."
echo ""
if [ ! -f "$ENV_FILE" ]; then
  echo "ERROR: $ENV_FILE not found. Run Day 1 script first."
  exit 1
fi
source "$ENV_FILE"
if [ -z "$INSTANCE_ID" ] || [ -z "$REGION" ]; then
  echo "ERROR: INSTANCE_ID or REGION missing in $ENV_FILE"
  exit 1
fi
echo "Instance ID : $INSTANCE_ID"
echo "Region      : $REGION"
echo "SG_ID       : $SG_ID"
echo "VPC_ID      : $VPC_ID"
echo ""

echo "Step-I: 'Stop' Instance"
echo ""
aws ec2 stop-instances \
        --instance-ids $INSTANCE_ID \
        --region $REGION
echo "Waiting for instance to stop fully .."
echo ""
aws ec2 wait instance-stopped \
        --instance-ids $INSTANCE_ID \
        --region $REGION
echo "Instances: $INSTANCE_ID stopped!"
echo ""

echo "Step-II: Creating Golden AMI"
echo ""
AMI_NAME="golden-ami-day2-$(date +%Y%m%d-%H%M%S)"
GOLDEN_AMI_ID=$(
aws ec2 create-image \
        --instance-id $INSTANCE_ID \
        --name "$AMI_NAME" \
        --description "Golden AMI-Nginx Pre-Configured - Day2" \
        --region $REGION \
        --query "ImageId" \
        --output text
)
if [ -z "$GOLDEN_AMI_ID" ] || [ "$GOLDEN_AMI_ID" == "None" ]; then
  echo "ERROR: AMI creation failed. Exiting."
  exit 1
fi
echo "Golden AMI requested: $GOLDEN_AMI_ID"
echo ""
echo "Waiting for AMI to become available (this can take a few minutes)..."
echo ""
aws ec2 wait image-available --image-ids $GOLDEN_AMI_ID --region $REGION
echo "Golden AMI is now available."
echo ""

echo "Step-III: Verify AMI details"
echo ""
aws ec2 describe-images \
        --image-ids $GOLDEN_AMI_ID \
        --region $REGION \
        --query "Images[0].{Name: Name, State: State, ImageId: ImageId, CreationDate: CreationDate}" \
        --output table
echo ""

echo "Step-IV: Launching new Instance from GOLDEN AMI ID ( which is pre configured with nginx server"
echo ""

# Capture full JSON output (not --query/--output text) so we always see
# the real response, and extraction doesn't silently break on warnings.
RUN_OUTPUT=$(
aws ec2 run-instances \
        --image-id $GOLDEN_AMI_ID \
        --instance-type t3.micro \
        --security-group-ids $SG_ID \
        --metadata-options "HttpEndpoint=enabled,HttpTokens=required" \
        --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=golden-ami-test}]" \
        --region $REGION \
        --output json 2>&1
)

echo "$RUN_OUTPUT"
echo ""

NEW_INSTANCE_ID_FROM_GOLDEN_AMI_ID=$(
echo "$RUN_OUTPUT" | grep -o '"InstanceId": *"[^"]*"' | head -1 | cut -d'"' -f4
)

if [ -z "$NEW_INSTANCE_ID_FROM_GOLDEN_AMI_ID" ]; then
  echo "ERROR: New instance launch from Golden AMI failed. Exiting."
  echo "Review the raw AWS output above for the actual error."
  exit 1
fi

echo "Waiting for new Instances to be running state "
echo ""
aws ec2 wait instance-running \
        --instance-ids $NEW_INSTANCE_ID_FROM_GOLDEN_AMI_ID \
        --region $REGION
echo "new instance is running now"
echo "InstanceId of new Instance is: $NEW_INSTANCE_ID_FROM_GOLDEN_AMI_ID"
echo ""

NEW_INSTANCE_PUBLIC_IP=$(
aws ec2 describe-instances \
        --instance-ids $NEW_INSTANCE_ID_FROM_GOLDEN_AMI_ID \
        --query "Reservations[0].Instances[0].PublicIpAddress" \
        --output text \
        --region $REGION
)
echo "Now you can Browse your 'PublicId' to check for Appication Access from New Instance"
echo "Your PublicIp: $NEW_INSTANCE_PUBLIC_IP"
echo ""
echo ""
echo "============================================"
echo "  DAY 2 NEW INSTANCE FROM CUSTOM AMI  COMPLETE"
echo "============================================"
echo "Instance ID  : $NEW_INSTANCE_ID_FROM_GOLDEN_AMI_ID"
echo "Public IP    : $NEW_INSTANCE_PUBLIC_IP"
echo "Security Grp : $SG_ID"
echo "AMI used     : $GOLDEN_AMI_ID"
echo "VPC          : $VPC_ID"
echo ""
echo "Visit the new instance's public IP to verify Nginx is pre-installed:"
echo "  http://$NEW_INSTANCE_PUBLIC_IP"
echo ""
echo "To connect via SSM (if LabInstanceProfile attached):"
echo "  aws ssm start-session --target $NEW_INSTANCE_ID_FROM_GOLDEN_AMI_ID --region $REGION"
echo "============================================"

cat >> "$ENV_FILE" << ENV
GOLDEN_AMI_ID=$GOLDEN_AMI_ID
AMI_NAME=$AMI_NAME
NEW_INSTANCE_ID_FROM_GOLDEN_AMI_ID=$NEW_INSTANCE_ID_FROM_GOLDEN_AMI_ID
NEW_INSTANCE_PUBLIC_IP=$NEW_INSTANCE_PUBLIC_IP
ENV
echo "saved day2 resource IDs to $ENV_FILE"
