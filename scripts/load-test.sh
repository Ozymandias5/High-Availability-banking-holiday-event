#!/bin/bash

set -e

echo "=========================================="
echo "Payment API Load Testing Script"
echo "=========================================="
echo ""

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Check if k6 is installed
if ! command -v k6 &> /dev/null; then
    echo -e "${RED}Error: k6 is not installed${NC}"
    exit 1
fi

# Get the load balancer URL
echo -e "${YELLOW}Getting Load Balancer URL...${NC}"
API_URL=$(kubectl get svc payment-api-service -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "")

if [ -z "$API_URL" ]; then
    echo -e "${RED}Error: Could not find payment-api-service load balancer${NC}"
    echo "Make sure the service is deployed and the load balancer is ready"
    exit 1
fi

API_URL="http://${API_URL}"
echo -e "${GREEN}Load Balancer URL: ${API_URL}${NC}"
echo ""

# Check if API is reachable
echo -e "${YELLOW}Checking API health...${NC}"
if curl -s -f "${API_URL}/health" > /dev/null 2>&1; then
    echo -e "${GREEN}✓ API is healthy${NC}"
else
    echo -e "${RED}✗ API is not responding. Waiting 30 seconds...${NC}"
    sleep 30
    if ! curl -s -f "${API_URL}/health" > /dev/null 2>&1; then
        echo -e "${RED}Error: API still not responding${NC}"
        exit 1
    fi
    echo -e "${GREEN}✓ API is now healthy${NC}"
fi
echo ""

# Duration parameter (optional)
DURATION=${1:-"default"}

if [ "$DURATION" = "quick" ]; then
    echo -e "${YELLOW}Running QUICK load test (30 seconds)...${NC}"
    k6 run --duration 30s --vus 50 -e API_URL="$API_URL" "$(dirname "$0")/load-test.js"
elif [ "$DURATION" = "extended" ]; then
    echo -e "${YELLOW}Running EXTENDED load test (10 minutes)...${NC}"
    k6 run --duration 10m --vus 200 -e API_URL="$API_URL" "$(dirname "$0")/load-test.js"
else
    echo -e "${YELLOW}Running DEFAULT load test scenario...${NC}"
    k6 run -e API_URL="$API_URL" "$(dirname "$0")/load-test.js"
fi

echo ""
echo -e "${GREEN}=========================================="
echo "Load test completed!"
echo "==========================================${NC}"
echo ""
echo "Monitor the results in Grafana:"
echo "1. Get Grafana URL: kubectl get svc grafana -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'"
echo "2. Login with username: admin, password: admin123"
echo "3. Check the Payment API Dashboard"
