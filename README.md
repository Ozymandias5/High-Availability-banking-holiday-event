# Holiday Payment API - Auto-Scaling Infrastructure

## 🎯 Project Overview

A production-ready, highly-available payment processing API built with Kubernetes auto-scaling to handle sudden traffic spikes (Black Friday, holidays, etc.). Demonstrates DevOps best practices including Infrastructure-as-Code, containerization, auto-scaling, monitoring, and observability.

## 🏗️ Architecture


[pic]


## 🚀 Technologies Used

- **Infrastructure**: Terraform, AWS (EKS, VPC, EC2, ALB)
- **Container Orchestration**: Kubernetes, Docker
- **Application**: Node.js, Express
- **Monitoring**: Prometheus, Grafana
- **Load Testing**: k6
- **CI/CD Ready**: Helm charts, automated deployment scripts

## 📋 Features

### 1. **Auto-Scaling**
- Horizontal Pod Autoscaler (HPA) monitors CPU/Memory
- Scales from 2 to 20 pods based on load
- Automatic scale-down after traffic normalizes

### 2. **High Availability**
- Multi-AZ deployment across 2 availability zones
- Load balancer distributes traffic evenly
- Self-healing: Kubernetes restarts failed pods

### 3. **Fraud Detection**
- Rate limiting (50 requests/minute per IP)
- Blocks suspicious traffic patterns
- Metrics tracked in Prometheus

### 4. **Monitoring & Observability**
- Real-time Grafana dashboards
- Prometheus metrics collection
- Custom alerts for scaling events

### 5. **Cost Optimization**
- Uses t3.medium instances (affordable)
- Auto-scales down during low traffic
- Easy teardown script to stop all charges

## 📁 Project Structure


[pic]



## 🛠️ Prerequisites

- AWS Account with CLI configured
- Terraform >= 1.0
- kubectl >= 1.20
- Docker >= 20.0
- Helm >= 3.0
- k6 (load testing tool)

## 📖 Deployment Guide

### Step 1: Deploy Infrastructure (10-15 minutes)
```bash
cd ~/holiday-autoscale-project
./scripts/deploy-infrastructure.sh



This creates:

VPC with public/private subnets across 2 AZs
EKS cluster with managed node group
Security groups and IAM roles

Step 2: Deploy Application (5 minutes)


./scripts/deploy-app.sh


This:

Builds Docker image
Pushes to Amazon ECR
Deploys to Kubernetes
Creates Load Balancer

Step 3: Deploy Monitoring (5 minutes)
bash./scripts/deploy-monitoring.sh
This installs:

Prometheus for metrics collection
Grafana with pre-configured dashboards

Step 4: Access Grafana
bash# Get Grafana URL
kubectl get svc grafana -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'

# Login credentials
Username: admin
Password: admin123
Step 5: Run Load Test
bash./scripts/load-test.sh
Watch in Grafana:

Pod count increases (2 → 20)
CPU usage spikes
Request rate increases
After 2 minutes: pods scale back down

🧪 Testing the API
bash# Get API URL
API_URL=$(kubectl get svc payment-api-service -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')

# Health check
curl http://$API_URL/health

# Process payment
curl -X POST http://$API_URL/api/payment \
  -H 'Content-Type: application/json' \
  -d '{"amount": 100, "currency": "USD"}'

# View metrics
curl http://$API_URL/metrics
📊 Key Metrics in Dashboards
Payment API Dashboard

Request rate (req/sec)
Response time (p50, p95)
Active pod count
CPU and memory usage
Payment success rate
Fraud attempts blocked

Auto-Scaling Dashboard

Pod count over time
CPU utilization vs target (50%)
Memory utilization vs target (70%)
Scale-up/down events

💰 Cost Breakdown
Running Costs (hourly):

EKS Control Plane: $0.10/hour
EC2 Nodes (2x t3.medium): ~$0.08/hour
Load Balancers: ~$0.05/hour
Data Transfer: Minimal for testing

Total: ~$0.23/hour or $5.52/day
💡 Cost Saving Tip: Run the destroy script immediately after testing!
🧹 Cleanup (IMPORTANT!)
To avoid charges, destroy all resources:
bash./scripts/destroy-all.sh
This will:

Delete all Kubernetes resources
Remove load balancers
Destroy EKS cluster
Delete VPC and networking
Clean up ECR repositories

Takes 10-15 minutes to complete.
🎓 What This Project Demonstrates
DevOps Skills
✅ Infrastructure as Code (Terraform)
✅ Container Orchestration (Kubernetes)
✅ CI/CD Pipeline Ready
✅ Monitoring & Observability
✅ Cloud Architecture (AWS)
✅ Auto-scaling & High Availability
✅ Cost Optimization
✅ Documentation & Best Practices
Technical Concepts

Multi-AZ deployment for fault tolerance
Horizontal Pod Autoscaling (HPA)
Prometheus metrics scraping
Grafana visualization
Load balancing strategies
Resource requests/limits
Health checks and self-healing

📝 Future Enhancements

 Add CI/CD pipeline (GitHub Actions)
 Implement blue-green deployments
 Add AlertManager for notifications
 Integrate with AWS CloudWatch
 Add SSL/TLS certificates
 Implement canary deployments
 Add distributed tracing (Jaeger)

🤝 Contributing
This is a portfolio project, but feedback is welcome!
📄 License
MIT License - Feel free to use for learning and portfolio purposes.
👤 Author
Your Name
[Your LinkedIn] | [Your GitHub] | [Your Email]

Built with ❤️ to demonstrate DevOps expertise
