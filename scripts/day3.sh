#!/bin/bash
#
set -e
PROJECT_DIR="$HOME/golden-ami-pipeline"
ENV_FILE="$PROJECT_DIR/day1_resources.env"

echo "Loading saved resources..."
echo ""

if [ ! -f "$ENV_FILE" ]; then
  echo "ERROR: $ENV_FILE not found. Run Day 1 and Day 2 scripts first."
  exit 1
fi

source "$ENV_FILE"

echo "GOLDEN_AMI_ID : $GOLDEN_AMI_ID"
echo "SG_ID         : $SG_ID"
echo "REGION        : $REGION"
echo ""

if [ -z "$GOLDEN_AMI_ID" ] || [ -z "$SG_ID" ] || [ -z "$REGION" ]; then
  echo "ERROR: GOLDEN_AMI_ID, SG_ID, or REGION missing in $ENV_FILE"
  exit 1
fi

echo "Step-I: Preparing User Data for automated app updates"
echo ""

# This User Data runs on every new instance launched from the Launch Template.
# It pulls the latest version of the page content, so the Golden AMI stays
# generic/reusable while content/config can still be updated at launch time.
cat > /tmp/user-data-day3.sh << 'EOF'
#!/bin/bash
systemctl enable nginx
systemctl start nginx

cat > /var/www/html/index.html << 'HTML'
<!DOCTYPE html>
<html>
<head><title>Golden AMI Project - Day 3</title></head>
<body style="font-family: Arial; text-align: center; margin-top: 50px;">
  <h1>Project Day 3 - Launch Template + User Data</h1>
  <p>Launched from Golden AMI | App content updated via User Data at boot</p>
  <p>Golden AMI Pipeline Project - Day 3/7</p>
</body>
</html>
HTML

systemctl restart nginx
EOF

USER_DATA_B64=$(base64 -w 0 /tmp/user-data-day3.sh)

echo "Step-II: Creating Launch Template"
echo ""

LAUNCH_TEMPLATE_NAME="golden-ami-template-day3"

LT_OUTPUT=$(
aws ec2 create-launch-template \
  --launch-template-name "$LAUNCH_TEMPLATE_NAME" \
  --version-description "Day3 - Golden AMI + User Data for app updates" \
  --launch-template-data "{
    \"ImageId\":\"$GOLDEN_AMI_ID\",
    \"InstanceType\":\"t3.micro\",
    \"SecurityGroupIds\":[\"$SG_ID\"],
    \"MetadataOptions\":{
      \"HttpEndpoint\":\"enabled\",
      \"HttpTokens\":\"required\",
      \"HttpPutResponseHopLimit\":2
    },
    \"UserData\":\"$USER_DATA_B64\",
    \"TagSpecifications\":[{
      \"ResourceType\":\"instance\",
      \"Tags\":[{\"Key\":\"Name\",\"Value\":\"golden-ami-day3\"},{\"Key\":\"Project\",\"Value\":\"GoldenAMI\"}]
    }]
  }" \
  --region $REGION \
  --output json 2>&1
)

echo "$LT_OUTPUT"
echo ""

LAUNCH_TEMPLATE_ID=$(
echo "$LT_OUTPUT" | grep -o '"LaunchTemplateId": *"[^"]*"' | head -1 | cut -d'"' -f4
)

if [ -z "$LAUNCH_TEMPLATE_ID" ]; then
  echo "ERROR: Launch Template creation failed. Exiting."
  echo "Review the raw AWS output above for the actual error."
  exit 1
fi

echo "Launch Template created: $LAUNCH_TEMPLATE_ID"
echo ""

echo "Step-III: Verify Launch Template details"
echo ""

aws ec2 describe-launch-templates \
  --launch-template-ids $LAUNCH_TEMPLATE_ID \
  --region $REGION \
  --query "LaunchTemplates[0].{Name:LaunchTemplateName,Id:LaunchTemplateId,DefaultVersion:DefaultVersionNumber,LatestVersion:LatestVersionNumber}" \
  --output table

echo ""
echo "Step-IV: Launching instance from Launch Template"
echo ""

RUN_OUTPUT=$(
aws ec2 run-instances \
  --launch-template "LaunchTemplateId=$LAUNCH_TEMPLATE_ID,Version=\$Latest" \
  --region $REGION \
  --output json 2>&1
)

echo "$RUN_OUTPUT"
echo ""

LT_INSTANCE_ID=$(
echo "$RUN_OUTPUT" | grep -o '"InstanceId": *"[^"]*"' | head -1 | cut -d'"' -f4
)

if [ -z "$LT_INSTANCE_ID" ]; then
  echo "ERROR: Instance launch from Launch Template failed. Exiting."
  echo "Review the raw AWS output above for the actual error."
  exit 1
fi

echo "Waiting for instance to be running..."
echo ""

aws ec2 wait instance-running --instance-ids $LT_INSTANCE_ID --region $REGION

echo "Instance from Launch Template is running: $LT_INSTANCE_ID"
echo ""

LT_PUBLIC_IP=$(
aws ec2 describe-instances \
  --instance-ids $LT_INSTANCE_ID \
  --query "Reservations[0].Instances[0].PublicIpAddress" \
  --output text \
  --region $REGION
)

echo ""
echo "============================================"
echo "  DAY 3 SETUP COMPLETE"
echo "============================================"
echo "Launch Template ID : $LAUNCH_TEMPLATE_ID"
echo "Launch Template    : $LAUNCH_TEMPLATE_NAME"
echo "New Instance ID    : $LT_INSTANCE_ID"
echo "Public IP          : $LT_PUBLIC_IP"
echo "Golden AMI used    : $GOLDEN_AMI_ID"
echo ""
echo "Visit the new instance's public IP to verify the User Data update applied:"
echo "  http://$LT_PUBLIC_IP"
echo ""
echo "To check User Data execution logs on the instance via SSM:"
echo "  aws ssm start-session --target $LT_INSTANCE_ID --region $REGION"
echo "  then run: sudo cat /var/log/cloud-init-output.log"
echo "============================================"

cat >> "$ENV_FILE" << ENV
LAUNCH_TEMPLATE_ID=$LAUNCH_TEMPLATE_ID
LAUNCH_TEMPLATE_NAME=$LAUNCH_TEMPLATE_NAME
LT_INSTANCE_ID=$LT_INSTANCE_ID
LT_PUBLIC_IP=$LT_PUBLIC_IP
ENV

echo "saved day3 resource IDs to $ENV_FILE"
