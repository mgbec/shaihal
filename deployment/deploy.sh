#!/bin/bash
# Enterprise deployment script for supply chain security

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo "🚀 Supply Chain Security - Enterprise Deployment"
echo "================================================"
echo ""

# Check prerequisites
echo "Checking prerequisites..."
command -v terraform >/dev/null 2>&1 || { echo "❌ terraform not found"; exit 1; }
command -v aws >/dev/null 2>&1 || { echo "❌ aws cli not found"; exit 1; }
command -v jq >/dev/null 2>&1 || { echo "❌ jq not found"; exit 1; }
command -v npm >/dev/null 2>&1 || { echo "❌ npm not found"; exit 1; }

echo "✅ Prerequisites met"
echo ""

# Build Lambda function
echo "Building Lambda function..."
cd lambda/dependency-scanner
npm install --production
zip -r ../dependency-scanner.zip . -x "*.git*" "node_modules/.cache/*"
cd ../..
echo "✅ Lambda function built"
echo ""

# Initialize Terraform
echo "Initializing Terraform..."
cd terraform
terraform init
echo "✅ Terraform initialized"
echo ""

# Validate configuration
echo "Validating Terraform configuration..."
terraform validate
echo "✅ Configuration valid"
echo ""

# Plan deployment
echo "Planning deployment..."
terraform plan -out=tfplan
echo ""

# Confirm deployment
read -p "Deploy infrastructure? (yes/no): " confirm
if [ "$confirm" != "yes" ]; then
    echo "Deployment cancelled"
    exit 0
fi

# Apply Terraform
echo "Deploying infrastructure..."
terraform apply tfplan
echo "✅ Infrastructure deployed"
echo ""

# Get outputs
LAMBDA_URL=$(terraform output -raw lambda_function_url)
S3_BUCKET=$(terraform output -raw s3_bucket_name)
SNS_TOPIC=$(terraform output -raw sns_topic_arn)

echo "================================================"
echo "Deployment Complete!"
echo "================================================"
echo ""
echo "Lambda Function URL: $LAMBDA_URL"
echo "S3 Bucket: $S3_BUCKET"
echo "SNS Topic: $SNS_TOPIC"
echo ""
echo "Next steps:"
echo "1. Configure GitHub webhooks: $LAMBDA_URL"
echo "2. Deploy security workflow to repositories"
echo "3. Configure developer workstations"
echo "4. Train security team"
