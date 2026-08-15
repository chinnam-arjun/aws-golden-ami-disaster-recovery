#!/bin/bash
# ============================================================
# Day 1: Launch EC2, configure web server manually
# Project: Golden AMI Pipeline + Auto-Recovery Web App
# Region: us-east-1 (N.virginia) | AWS Academy Free Account
# ============================================================

set -e

REGION="us-east-1"
INSTANCE_NAME="golden-ami-day1"
SG_NAME="golden-ami-sg"
PROJECT_DIR="/home/arjun-chinnam/golden-ami-pipeline"

#mkdir -p "$PROJECT_DIR"

echo "Getting default VPC ID..."
echo ""

VPC_ID=$(
aws ec2 describe-vpcs \
  --filters "Name=isDefault,Values=true" \
  --query "Vpcs[0].VpcId" \
  --output text \
  --region $REGION
)

if [ -z "$VPC_ID" ] || [ "$VPC_ID" == "None" ]; then
  echo "ERROR: Could not find default VPC. Exiting."
  exit 1
fi

echo "Default VPC ID: $VPC_ID"
echo ""

echo "Creating security group..."
echo ""

SG_ID=$(
aws ec2 create-security-group \
  --group-name "$SG_NAME" \
  --description "SG for golden-ami-image project - day1" \
  --vpc-id $VPC_ID \
  --region $REGION \
  --query "GroupId" \
  --output text
)

if [ -z "$SG_ID" ] || [ "$SG_ID" == "None" ]; then
  echo "ERROR: Security group creation failed. Exiting."
  exit 1
fi

echo "Security group created: $SG_ID"
echo ""

MY_IP=$(curl -s https://checkip.amazonaws.com)
echo "Your public IP: $MY_IP"
echo ""

echo "Adding inbound rules..."
# HTTP open to everyone
aws ec2 authorize-security-group-ingress \
  --group-id $SG_ID \
  --protocol tcp --port 80 --cidr 0.0.0.0/0 \
  --region $REGION

# SSH restricted to your IP only (fallback access)
aws ec2 authorize-security-group-ingress \
  --group-id $SG_ID \
  --protocol tcp --port 22 --cidr ${MY_IP}/32 \
  --region $REGION

echo "Inbound rules added (HTTP: open, SSH: $MY_IP only)"
echo ""

echo "Getting latest Ubuntu 24.04 AMI ID for $REGION..."
echo ""

AMI_ID=$(
aws ec2 describe-images \
  --owners 099720109477 \
  --filters "Name=name,Values=ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*" "Name=state,Values=available" \
  --query "sort_by(Images, &CreationDate)[-1].ImageId" \
  --output text \
  --region $REGION
)

if [ -z "$AMI_ID" ] || [ "$AMI_ID" == "None" ]; then
  echo "ERROR: Could not find Ubuntu AMI in $REGION. Exiting."
  exit 1
fi

echo "Using Ubuntu 24.04 AMI: $AMI_ID"
echo ""

echo "Checking SSM instance profile..."
echo ""

IAM_PROFILE="LabInstanceProfile"

if aws iam get-instance-profile --instance-profile-name $IAM_PROFILE > /dev/null 2>&1; then
  echo "Found instance profile: $IAM_PROFILE"
  IAM_PARAM="--iam-instance-profile Name=$IAM_PROFILE"
else
  echo "WARNING: $IAM_PROFILE not found. Instance will launch WITHOUT SSM."
  echo "You will need SSH key pair instead."
  echo "Check IAM > Roles in console for the correct profile name."
  IAM_PARAM=""
fi
echo ""

echo "Preparing User Data (Nginx install + page)..."
echo ""

cat > /tmp/user-data.sh << 'EOF'
#!/bin/bash
apt update -y
apt install nginx -y
systemctl enable nginx
systemctl start nginx

cat > /var/www/html/index.html << 'HTML'
<!DOCTYPE html>
<html>
<head><title>Golden AMI Project - Day 1</title></head>
<body style="font-family: Arial; text-align: center; margin-top: 50px;">
  <h1>Project Day 1 - Manual Setup</h1>
  <p>EC2 + Nginx configured manually | IMDSv2 enforced</p>
  <p>Golden AMI Pipeline Project - Day 1/7</p>
</body>
</html>
HTML
EOF

echo "Launching EC2 instance..."
echo ""

INSTANCE_ID=$(
aws ec2 run-instances \
  --image-id $AMI_ID \
  --instance-type t3.micro \
  --security-group-ids $SG_ID \
  $IAM_PARAM \
  --metadata-options "HttpEndpoint=enabled,HttpTokens=required,HttpPutResponseHopLimit=2" \
  --user-data file:///tmp/user-data.sh \
  --tag-specifications "ResourceType=instance,Tags=[{Key=Name,Value=$INSTANCE_NAME},{Key=Project,Value=GoldenAMI}]" \
  --region $REGION \
  --query "Instances[0].InstanceId" --output text
)

if [ -z "$INSTANCE_ID" ] || [ "$INSTANCE_ID" == "None" ]; then
  echo "ERROR: Instance launch failed. Exiting."
  exit 1
fi

echo "Instance launched: $INSTANCE_ID"
echo "Waiting for instance to be running..."
echo ""

aws ec2 wait instance-running --instance-ids $INSTANCE_ID --region $REGION

echo "Getting public IP..."
echo ""

PUBLIC_IP=$(
aws ec2 describe-instances \
  --instance-ids $INSTANCE_ID \
  --query "Reservations[0].Instances[0].PublicIpAddress" \
  --output text \
  --region $REGION
)

echo ""
echo "============================================"
echo "  DAY 1 SETUP COMPLETE"
echo "============================================"
echo "Instance ID  : $INSTANCE_ID"
echo "Public IP    : $PUBLIC_IP"
echo "Security Grp : $SG_ID"
echo "AMI used     : $AMI_ID"
echo "VPC          : $VPC_ID"
echo ""
echo "Wait ~30-60s for User Data (Nginx install) to finish, then visit:"
echo "  http://$PUBLIC_IP"
echo ""
echo "To connect via SSM (if LabInstanceProfile attached):"
echo "  aws ssm start-session --target $INSTANCE_ID --region $REGION"
echo "============================================"

cat > "$PROJECT_DIR/day1_resources.env" << ENV
INSTANCE_ID=$INSTANCE_ID
SG_ID=$SG_ID
AMI_ID=$AMI_ID
PUBLIC_IP=$PUBLIC_IP
VPC_ID=$VPC_ID
REGION=$REGION
ENV

echo "Saved resource IDs to $HOME/day1_resources.env"
