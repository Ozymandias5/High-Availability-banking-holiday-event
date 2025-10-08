#!/bin/bash

set -e

echo "=========================================="
echo "Infrastructure Destruction Script"
echo "=========================================="
echo ""

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${RED}WARNING: This will destroy ALL infrastructure and resources!${NC}"
echo -e "${YELLOW}This includes:${NC}"
echo "  - Kubernetes deployments and services"
echo "  - Prometheus and Grafana"
echo "  - EKS cluster and worker nodes"
echo "  - VPC, subnets, and networking"
echo "  - ECR repositories"
echo ""
read -p "Are you sure you want to continue? (type 'yes' to confirm): " confirm

if [ "$confirm" != "yes" ]; then
    echo -e "${GREEN}Destruction cancelled${NC}"
    exit 0
fi

echo ""
echo -e "${YELLOW}Step 1: Deleting Kubernetes resources...${NC}"

# Delete HPA
if kubectl get hpa payment-api-hpa > /dev/null 2>&1; then
    kubectl delete hpa payment-api-hpa
    echo -e "${GREEN}✓ HPA deleted${NC}"
fi

# Delete Grafana
if helm list | grep -q grafana; then
    helm uninstall grafana --wait
    echo -e "${GREEN}✓ Grafana uninstalled${NC}"
fi

# Delete Prometheus
if helm list | grep -q prometheus; then
    helm uninstall prometheus --wait
    echo -e "${GREEN}✓ Prometheus uninstalled${NC}"
fi

# Delete application service (this removes the load balancer)
if kubectl get svc payment-api-service > /dev/null 2>&1; then
    kubectl delete svc payment-api-service
    echo -e "${GREEN}✓ Application service deleted${NC}"
    echo -e "${YELLOW}Waiting for load balancer to be removed (60 seconds)...${NC}"
    sleep 60
fi

# Delete application deployment
if kubectl get deployment payment-api > /dev/null 2>&1; then
    kubectl delete deployment payment-api
    echo -e "${GREEN}✓ Application deployment deleted${NC}"
fi

echo -e "${GREEN}✓ All Kubernetes resources deleted${NC}"
echo ""

echo -e "${YELLOW}Step 2: Destroying Terraform infrastructure...${NC}"
echo -e "${YELLOW}This will take 10-15 minutes...${NC}"
cd "$(dirname "$0")/../terraform"
terraform destroy -auto-approve

echo -e "${GREEN}✓ Terraform infrastructure destroyed${NC}"
echo ""

echo -e "${YELLOW}Step 3: Cleaning up ECR repositories...${NC}"
AWS_REGION=$(aws configure get region 2>/dev/null || echo "us-east-1")
if aws ecr describe-repositories --repository-names payment-api --region "$AWS_REGION" > /dev/null 2>&1; then
    # Delete all images first
    aws ecr list-images --repository-name payment-api --region "$AWS_REGION" --query 'imageIds[*]' --output json | \
    jq -r '.[] | "\(.imageDigest)"' | \
    xargs -I {} aws ecr batch-delete-image --repository-name payment-api --region "$AWS_REGION" --image-ids imageDigest={} 2>/dev/null || true
    
    # Delete repository
    aws ecr delete-repository --repository-name payment-api --region "$AWS_REGION" --force 2>/dev/null || true
    echo -e "${GREEN}✓ ECR repository deleted${NC}"
else
    echo -e "${YELLOW}No ECR repository found${NC}"
fi
echo ""

echo -e "${YELLOW}Step 4: Cleaning up local files...${NC}"
cd "$(dirname "$0")/../"
rm -f k8s/deployment-updated.yaml
rm -f terraform/tfplan
rm -f terraform/.terraform.lock.hcl
rm -rf terraform/.terraform
echo -e "${GREEN}✓ Local files cleaned${NC}"
echo ""

echo -e "${GREEN}=========================================="
echo "All infrastructure destroyed successfully!"
echo "==========================================${NC}"
echo ""
echo "Your AWS account should no longer incur charges from this project."
echo "You can verify by checking the AWS Console:"
echo "  - EC2 Dashboard (no running instances)"
echo "  - EKS Dashboard (no clusters)"
echo "  - VPC Dashboard (VPC deleted)"
