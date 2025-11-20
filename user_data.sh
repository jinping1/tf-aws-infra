#!/bin/bash

# Wait for network to be ready
sleep 10
set -euo pipefail
trap 'echo "User-data failed at line $LINENO"' ERR

# Log all output
exec > >(tee -a /var/log/user-data.log)
exec 2>&1

echo "Starting user data script execution at $(date)"


# ============================================
# Retrieve DB password from Secrets Manager ✅【新增】
# ============================================
# 这里依赖两个变量由 Terraform 传入：
#   - ${db_secret_id}  : Secrets Manager 的 secret ID/name/ARN
#   - ${aws_region}    : 区域，例如 us-east-1
echo "Fetching DB password from Secrets Manager: ${db_secret_id} in region ${aws_region}..."

# 如果你在 AMI 里已经装了 awscli，可以不再安装；若不放心可以取消下面两行的注释
# apt-get update -y
# apt-get install -y awscli jq

DB_PASSWORD=$(aws secretsmanager get-secret-value \
  --secret-id "${db_secret_id}" \
  --region "${aws_region}" \
  --query SecretString \
  --output text)

if [ -z "$DB_PASSWORD" ]; then
  echo "❌ Failed to retrieve DB password from Secrets Manager"
  exit 1
fi

echo "✅ Successfully retrieved DB password from Secrets Manager"





# ============================================
# Write Spring Boot environment variables
# ============================================
cat >> /etc/environment << EOF
SPRING_DATASOURCE_URL=jdbc:mysql://${db_host}:3306/${db_name}?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC
SPRING_DATASOURCE_USERNAME=${db_user}
SPRING_DATASOURCE_PASSWORD=${db_pass}
SERVER_ADDRESS=0.0.0.0
SERVER_PORT=8080
AWS_REGION=us-east-1
STORAGE_TYPE=s3
S3_BUCKET_NAME=${s3_bucket_name}
AWS_S3_REGION=us-east-1
STORAGE_S3_REGION=us-east-1
EOF

# ============================================
# Setup Users and Permissions
# ============================================
echo "Setting up users and permissions..."

# Ensure csye6225 user exists
if ! id "csye6225" &>/dev/null; then
    echo "Creating csye6225 user..."
    useradd -r -m -s /bin/bash csye6225
fi

# ============================================
# Create Directory Structure
# ============================================
echo "Creating directory structure..."

# Create application log directory
mkdir -p /opt/csye6225/logs

# Set ownership and permissions for application
chown -R csye6225:csye6225 /opt/csye6225
chmod 755 /opt/csye6225
chmod 755 /opt/csye6225/logs

# Create initial log files to ensure they exist
touch /opt/csye6225/logs/application.log
touch /opt/csye6225/logs/application.json
touch /var/log/user-data.log

# Set proper permissions for log files
chown csye6225:csye6225 /opt/csye6225/logs/*.log
chown csye6225:csye6225 /opt/csye6225/logs/*.json
chmod 644 /opt/csye6225/logs/*
chmod 644 /var/log/user-data.log

# ============================================
# Configure CloudWatch Agent
# ============================================
echo "Configuring CloudWatch Agent..."

# Get instance metadata
INSTANCE_ID=$(ec2-metadata --instance-id | cut -d " " -f 2)
REGION=${aws_region}

# Create CloudWatch Agent directories with proper permissions
mkdir -p /var/log/amazon/cloudwatch
mkdir -p /opt/aws/amazon-cloudwatch-agent/logs
mkdir -p /opt/aws/amazon-cloudwatch-agent/etc

# Set permissive permissions for CloudWatch Agent directories
chmod 777 /var/log/amazon/cloudwatch
chmod 777 /opt/aws/amazon-cloudwatch-agent/logs

# Create CloudWatch Agent configuration
# Using root user to avoid permission issues
cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json <<EOC
{
  "agent": {
    "metrics_collection_interval": 60,
    "run_as_user": "root",
    "region": "${aws_region}",
    "debug": false
  },
  "logs": {
    "logs_collected": {
      "files": {
        "collect_list": [
          {
            "file_path": "/opt/csye6225/logs/application.log",
            "log_group_name": "/aws/ec2/csye6225-webapp",
            "log_stream_name": "{instance_id}/application",
            "timestamp_format": "%Y-%m-%d %H:%M:%S.%f",
            "multi_line_start_pattern": "^[0-9]{4}-[0-9]{2}-[0-9]{2}"
          },
          {
            "file_path": "/opt/csye6225/logs/application.json",
            "log_group_name": "/aws/ec2/csye6225-webapp",
            "log_stream_name": "{instance_id}/application-json"
          },
          {
            "file_path": "/var/log/user-data.log",
            "log_group_name": "/aws/ec2/csye6225-webapp",
            "log_stream_name": "{instance_id}/user-data"
          }
        ]
      }
    }
  },
  "metrics": {
    "namespace": "CSYE6225/WebApp",
    "metrics_collected": {
      "cpu": {
        "measurement": [
          {"name": "cpu_usage_idle", "rename": "CPU_IDLE", "unit": "Percent"},
          {"name": "cpu_usage_iowait", "rename": "CPU_IOWAIT", "unit": "Percent"},
          {"name": "cpu_usage_user", "rename": "CPU_USER", "unit": "Percent"},
          {"name": "cpu_usage_system", "rename": "CPU_SYSTEM", "unit": "Percent"}
        ],
        "metrics_collection_interval": 60,
        "totalcpu": false
      },
      "disk": {
        "measurement": [
          {"name": "used_percent", "rename": "DISK_USED_PERCENT", "unit": "Percent"},
          {"name": "free", "rename": "DISK_FREE", "unit": "Bytes"}
        ],
        "metrics_collection_interval": 60,
        "resources": ["/", "/opt"]
      },
      "mem": {
        "measurement": [
          {"name": "mem_used_percent", "rename": "MEM_USED_PERCENT", "unit": "Percent"},
          {"name": "mem_available", "rename": "MEM_AVAILABLE", "unit": "Bytes"}
        ],
        "metrics_collection_interval": 60
      },
      "netstat": {
        "measurement": [
          {"name": "tcp_established", "rename": "TCP_ESTABLISHED", "unit": "Count"}
        ],
        "metrics_collection_interval": 60
      }
    },
    "aggregation_dimensions": [["InstanceId"]]
  }
}
EOC

# Write initial log entries for testing
echo "$(date '+%Y-%m-%d %H:%M:%S.%3N') [main] INFO  startup - CloudWatch Agent Configuration Started" >> /opt/csye6225/logs/application.log
echo '{"@timestamp":"'$(date -Iseconds)'","level":"INFO","application":"csye6225-webapp","message":"System Initialization"}' >> /opt/csye6225/logs/application.json

# ============================================
# Start CloudWatch Agent
# ============================================
echo "Starting CloudWatch Agent..."

# Stop any existing CloudWatch Agent process
systemctl stop amazon-cloudwatch-agent || true
pkill -f amazon-cloudwatch-agent || true
sleep 2

# Clear any previous state
rm -rf /opt/aws/amazon-cloudwatch-agent/logs/* 2>/dev/null || true
rm -rf /var/lib/amazon/cloudwatch-agent/* 2>/dev/null || true

# Start CloudWatch Agent with configuration
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a fetch-config \
  -m ec2 \
  -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json \
  -s

# Enable CloudWatch Agent to start on boot
systemctl enable amazon-cloudwatch-agent

# Wait for service to stabilize
sleep 5

# Verify CloudWatch Agent is running
if systemctl is-active --quiet amazon-cloudwatch-agent; then
    echo "✅ CloudWatch Agent started successfully"
    echo "CloudWatch Agent Status:" >> /var/log/user-data.log
    systemctl status amazon-cloudwatch-agent --no-pager >> /var/log/user-data.log
    
    # Query agent status
    /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
      -a query -m ec2 >> /var/log/user-data.log 2>&1
else
    echo "⚠️ CloudWatch Agent failed to start - attempting with minimal config"
    
    # Log the failure
    systemctl status amazon-cloudwatch-agent --no-pager >> /var/log/user-data.log
    journalctl -u amazon-cloudwatch-agent -n 50 --no-pager >> /var/log/user-data.log
    
    # Create minimal configuration (fallback)
    cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent-minimal.json <<'EOC'
{
  "agent": {
    "run_as_user": "root"
  },
  "logs": {
    "logs_collected": {
      "files": {
        "collect_list": [
          {
            "file_path": "/opt/csye6225/logs/application.log",
            "log_group_name": "/aws/ec2/csye6225-webapp",
            "log_stream_name": "{instance_id}"
          }
        ]
      }
    }
  }
}
EOC
    
    # Try with minimal config
    /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
      -a fetch-config \
      -m ec2 \
      -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent-minimal.json \
      -s
    
    sleep 3
    
    if systemctl is-active --quiet amazon-cloudwatch-agent; then
        echo "✅ CloudWatch Agent started with minimal configuration"
    else
        echo "❌ CloudWatch Agent failed to start even with minimal configuration"
    fi
fi

# ============================================
# Start Spring Boot Application
# ============================================
echo "Starting Spring Boot application..."

# Copy logback configuration if it exists in the application
if [ -f /opt/csye6225/logback-spring.xml ]; then
    echo "Logback configuration found at /opt/csye6225/logback-spring.xml"
    chown csye6225:csye6225 /opt/csye6225/logback-spring.xml
fi

# Reload systemd and restart application
systemctl daemon-reload
systemctl restart springbootjdbc || true

# Wait for application to start
sleep 10

# Check application status
if systemctl is-active --quiet springbootjdbc; then
    echo "✅ Spring Boot application started successfully"
    echo "$(date '+%Y-%m-%d %H:%M:%S.%3N') [main] INFO  startup - Application started successfully" >> /opt/csye6225/logs/application.log
    echo '{"@timestamp":"'$(date -Iseconds)'","level":"INFO","application":"csye6225-webapp","message":"Application started successfully"}' >> /opt/csye6225/logs/application.json
else
    echo "❌ Spring Boot application failed to start"
    systemctl status springbootjdbc --no-pager >> /var/log/user-data.log
fi

# ============================================
# Custom Metrics Setup (Optional)
# ============================================
echo "Setting up custom metrics..."

# Create a script to send custom metrics
cat > /usr/local/bin/send-custom-metrics.sh <<'EOF'
#!/bin/bash
NAMESPACE="CSYE6225/WebApp"
INSTANCE_ID=$(ec2-metadata --instance-id | cut -d " " -f 2)

# Example: Send API request count metric
aws cloudwatch put-metric-data \
  --namespace "$NAMESPACE" \
  --metric-name "APIRequestCount" \
  --value 1 \
  --dimensions InstanceId=$INSTANCE_ID \
  --region ${aws_region} 2>/dev/null || true
EOF

chmod +x /usr/local/bin/send-custom-metrics.sh

# ============================================
# Final Verification and Summary
# ============================================
echo "============================================"
echo "User data script completed at $(date)"
echo "============================================"

# Configuration Summary
cat >> /var/log/user-data.log <<EOL

Configuration Summary:
- Database endpoint: ${db_host}
- Database name: ${db_name}
- S3 Bucket: ${s3_bucket_name}
- AWS Region: ${aws_region}
- Instance ID: $INSTANCE_ID

Log Files Created:
EOL

ls -la /opt/csye6225/logs/ >> /var/log/user-data.log 2>&1

# Service Status
echo -e "\nService Status:" >> /var/log/user-data.log
echo "CloudWatch Agent:" >> /var/log/user-data.log
systemctl is-active amazon-cloudwatch-agent >> /var/log/user-data.log 2>&1

echo "Spring Boot Application:" >> /var/log/user-data.log
systemctl is-active springbootjdbc >> /var/log/user-data.log 2>&1

# Test CloudWatch connectivity
echo -e "\nTesting CloudWatch access:" >> /var/log/user-data.log
aws logs describe-log-groups --region ${aws_region} --log-group-name-prefix "/aws/ec2/csye6225" >> /var/log/user-data.log 2>&1 || echo "CloudWatch access test failed" >> /var/log/user-data.log

# Create health check endpoint test
echo -e "\nTesting application health endpoint:" >> /var/log/user-data.log
sleep 5
curl -s -o /dev/null -w "Health check HTTP status: %%{http_code}\n" http://localhost:8080/healthz >> /var/log/user-data.log 2>&1 || echo "Health check not available yet" >> /var/log/user-data.log

echo "============================================"
echo "User data script execution completed"
echo "Check CloudWatch Logs in 2-3 minutes"
echo "Log Group: /aws/ec2/csye6225-webapp"
echo "============================================"