#!/bin/bash

set -e

echo "=========================================="
echo "Monitoring Stack Deployment Script"
echo "=========================================="
echo ""

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Add Helm repositories
echo -e "${YELLOW}Step 1: Adding Helm repositories...${NC}"
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update
echo -e "${GREEN}✓ Helm repositories added${NC}"
echo ""

# Install Prometheus
echo -e "${YELLOW}Step 2: Installing Prometheus...${NC}"
cd "$(dirname "$0")/../monitoring"
helm upgrade --install prometheus prometheus-community/prometheus \
  --namespace default \
  --values prometheus-values.yaml \
  --wait \
  --timeout 10m
echo -e "${GREEN}✓ Prometheus installed${NC}"
echo ""

# Install Grafana
echo -e "${YELLOW}Step 3: Installing Grafana...${NC}"
helm upgrade --install grafana grafana/grafana \
  --namespace default \
  --values grafana-values.yaml \
  --wait \
  --timeout 10m
echo -e "${GREEN}✓ Grafana installed${NC}"
echo ""

# Wait for services to get external IPs
echo -e "${YELLOW}Step 4: Waiting for load balancers...${NC}"
echo -e "${YELLOW}This may take 2-3 minutes...${NC}"
sleep 60

# Get Prometheus URL
PROMETHEUS_LB=$(kubectl get svc prometheus-server -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "pending")
if [ "$PROMETHEUS_LB" = "pending" ] || [ -z "$PROMETHEUS_LB" ]; then
    echo -e "${YELLOW}Prometheus load balancer is still provisioning${NC}"
else
    echo -e "${GREEN}Prometheus URL: http://${PROMETHEUS_LB}${NC}"
fi

# Get Grafana URL
GRAFANA_LB=$(kubectl get svc grafana -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "pending")
if [ "$GRAFANA_LB" = "pending" ] || [ -z "$GRAFANA_LB" ]; then
    echo -e "${YELLOW}Grafana load balancer is still provisioning${NC}"
else
    echo -e "${GREEN}Grafana URL: http://${GRAFANA_LB}${NC}"
fi
echo ""

echo -e "${GREEN}=========================================="
echo "Monitoring stack deployment completed!"
echo "==========================================${NC}"
echo ""
echo "Grafana Login Credentials:"
echo "  Username: admin"
echo "  Password: admin123"
echo ""
echo "If load balancers are still pending, run these commands:"
echo "  Prometheus: kubectl get svc prometheus-server -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'"
echo "  Grafana: kubectl get svc grafana -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'"
echo ""
echo "Next steps:"
echo "1. Access Grafana and login"
echo "2. Create custom dashboards"
echo "3. Run load tests to see auto-scaling"
