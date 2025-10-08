#!/bin/bash

set -e

echo "=========================================="
echo "Application Deployment Script"
echo "=========================================="
echo ""

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Get AWS account ID and region
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
AWS_REGION=$(cd "$(dirname "$0")/../terraform" && terraform output -raw region 2>/dev/null || echo "us-east-1")
ECR_REPO_NAME="payment-api"
IMAGE_TAG="latest"

echo -e "${YELLOW}AWS Account ID: ${AWS_ACCOUNT_ID}${NC}"
echo -e "${YELLOW}AWS Region: ${AWS_REGION}${NC}"
echo ""

# Check if ECR repository exists, create if not
echo -e "${YELLOW}Step 1: Checking ECR repository...${NC}"
if ! aws ecr describe-repositories --repository-names "$ECR_REPO_NAME" --region "$AWS_REGION" > /dev/null 2>&1; then
    echo -e "${YELLOW}Creating ECR repository...${NC}"
    aws ecr create-repository --repository-name "$ECR_REPO_NAME" --region "$AWS_REGION"
    echo -e "${GREEN}✓ ECR repository created${NC}"
else
    echo -e "${GREEN}✓ ECR repository exists${NC}"
fi
echo ""

# Login to ECR
echo -e "${YELLOW}Step 2: Logging into ECR...${NC}"
aws ecr get-login-password --region "$AWS_REGION" | docker login --username AWS --password-stdin "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
echo -e "${GREEN}✓ Logged into ECR${NC}"
echo ""

# Build Docker image
echo -e "${YELLOW}Step 3: Building Docker image...${NC}"
cd "$(dirname "$0")/../app"
docker build -t "$ECR_REPO_NAME:$IMAGE_TAG" .
echo -e "${GREEN}✓ Docker image built${NC}"
echo ""

# Tag image for ECR
echo -e "${YELLOW}Step 4: Tagging image for ECR...${NC}"
FULL_IMAGE_NAME="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${ECR_REPO_NAME}:${IMAGE_TAG}"
docker tag "$ECR_REPO_NAME:$IMAGE_TAG" "$FULL_IMAGE_NAME"
echo -e "${GREEN}✓ Image tagged${NC}"
echo ""

# Push to ECR
echo -e "${YELLOW}Step 5: Pushing image to ECR...${NC}"
docker push "$FULL_IMAGE_NAME"
echo -e "${GREEN}✓ Image pushed to ECR${NC}"
echo ""

# Update deployment manifest with actual image
echo -e "${YELLOW}Step 6: Updating Kubernetes deployment manifest...${NC}"
cd "$(dirname "$0")/../k8s"
sed "s|DOCKER_IMAGE_PLACEHOLDER|${FULL_IMAGE_NAME}|g" deployment.yaml > deployment-updated.yaml
echo -e "${GREEN}✓ Deployment manifest updated${NC}"
echo ""

# Deploy to Kubernetes
echo -e "${YELLOW}Step 7: Deploying to Kubernetes...${NC}"
kubectl apply -f deployment-updated.yaml
kubectl apply -f service.yaml
kubectl apply -f hpa.yaml
echo -e "${GREEN}✓ Application deployed${NC}"
echo ""

# Wait for deployment
echo -e "${YELLOW}Step 8: Waiting for deployment to be ready...${NC}"
kubectl rollout status deployment/payment-api --timeout=5m
echo -e "${GREEN}✓ Deployment is ready${NC}"
echo ""

# Get service URL
echo -e "${YELLOW}Step 9: Getting service URL...${NC}"
echo -e "${YELLOW}Waiting for load balancer (this may take 2-3 minutes)...${NC}"
sleep 30
LB_HOSTNAME=$(kubectl get svc payment-api-service -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "pending")

if [ "$LB_HOSTNAME" = "pending" ] || [ -z "$LB_HOSTNAME" ]; then
    echo -e "${YELLOW}Load balancer is still provisioning. Run this command to get the URL:${NC}"
    echo "kubectl get svc payment-api-service -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'"
else
    echo -e "${GREEN}Load Balancer URL: http://${LB_HOSTNAME}${NC}"
fi
echo ""

echo -e "${GREEN}=========================================="
echo "Application deployment completed!"
echo "==========================================${NC}"
echo ""
echo "To test the API:"
echo "1. Wait for load balancer (if pending above)"
echo "2. Test health: curl http://\$LB_URL/health"
echo "3. Test payment: curl -X POST http://\$LB_URL/api/payment -H 'Content-Type: application/json' -d '{\"amount\": 100}'"
