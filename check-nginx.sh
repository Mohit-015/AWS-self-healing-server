#!/bin/bash
# Get this server's instance ID and Region from instance metadata
TOKEN=$(curl -s -X PUT http://169.254.169.254/latest/api/token -H "X-aws-ec2-metadata-token-ttl-seconds: 60")
META=http://169.254.169.254/latest/meta-data
ID=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" $META/instance-id)
REGION=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" $META/placement/region)

# 1 = running, 0 = not running
if systemctl is-active --quiet nginx; then STATUS=1; else STATUS=0; fi

aws cloudwatch put-metric-data --region "$REGION" --namespace SelfHeal \
  --metric-name NginxUp --dimensions InstanceId="$ID" --value $STATUS

# Report root disk usage (percent)
DISK=$(df --output=pcent / | tail -n 1 | tr -dc '0-9')
aws cloudwatch put-metric-data --region "$REGION" --namespace SelfHeal \
  --metric-name DiskUsed --dimensions InstanceId="$ID" --value "$DISK" --unit Percent