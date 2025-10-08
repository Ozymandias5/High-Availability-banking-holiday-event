#!/bin/bash

set -e

echo "=========================================="
echo "Infrastructure Deployment Script"
echo "=========================================="
echo ""

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Change to terraform directory
cd "$(dirname "$0")/../terraform"

echo -e "${YELLOW}Step 1: Initializing Terraform...${NC}"
terraform init
echo -e "${GREEN}✓ Terraform initialized${NC}"
echo ""

echo -e "${YELLOW}Step 2: Validating Terraform configuration...${NC}"
terraform validate
echo -e "${GREEN}✓ Configuration is valid${NC}"
echo ""

echo -e "${YELLOW}Step 3: Planning infrastructure changes...${NC}"
terraform plan -out=tfplan
echo -e "${GREEN}✓ Plan created${NC}"
echo ""

echo -e "${RED}WARNING: This will create AWS resources that will incur costs!${NC}"
echo -e "${YELLOW}Estimated costs: ~$0.20-0.30 per hour for testing${NC}"
echo ""
read -p "Do you want to proceed with deployment? (yes/no): " confirm

if [ "$confirm" != "yes" ]; then
    echo -e "${RED}Deployment cancelled${NC}"
    rm -f tfplan
    exit 0
fi

echo ""
echo -e "${YELLOW}Step 4: Applying infrastructure changes...${NC}"
echo -e "${YELLOW}This will take 10-15 minutes. Please wait...${NC}"
terraform apply tfplan
rm -f tfplan
echo -e "${GREEN}✓ Infrastructure created${NC}"
echo ""

echo -e "${YELLOW}Step 5: Configuring kubectl...${NC}"
CLUSTER_NAME=$(terraform output -raw cluster_name)
AWS_REGION=$(terraform output -raw region)
aws eks update-kubeconfig --region "$AWS_REGION" --name "$CLUSTER_NAME"
echo -e "${GREEN}✓ kubectl configured${NC}"
echo ""

echo -e "${YELLOW}Step 6: Verifying cluster access...${NC}"
kubectl get nodes
echo -e "${GREEN}✓ Cluster is accessible${NC}"
echo ""

echo -e "${GREEN}=========================================="
echo "Infrastructure deployment completed!"
echo "==========================================${NC}"
echo ""
echo "Cluster Name: $CLUSTER_NAME"
echo "Region: $AWS_REGION"
echo ""
echo "Next steps:"
echo "1. Build and push Docker image"
echo "2. Deploy application to Kubernetes"
echo "3. Install monitoring stack"
