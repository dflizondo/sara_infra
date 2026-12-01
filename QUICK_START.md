# Quick Start Guide - Sara System Terraform

## ⚡ 5-Minute Setup

### 1. Install Terraform (if not already installed)
```bash
# macOS
brew install terraform

# Ubuntu/Debian
wget https://apt.releases.hashicorp.com/gpg
sudo apt-key add gpg
sudo apt-add-repository "deb https://apt.releases.hashicorp.com $(lsb_release -cs) main"
sudo apt-get update && sudo apt-get install terraform

# Windows
choco install terraform
```

### 2. Configure AWS Credentials
```bash
aws configure
# Enter: AWS Access Key ID, Secret Access Key, Default region, Output format
```

### 3. Prepare Terraform Variables
```bash
cd sara_infra
cp terraform.tfvars.example terraform.tfvars

# Edit terraform.tfvars with your values
# Minimum changes for DEV:
# - aws_region: your region
# - rds_instance_class: db.t3.micro
# - app_desired_count: 1
```

### 4. Build & Push Docker Images
```bash
# Get AWS Account ID
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
AWS_REGION=$(grep "aws_region" terraform.tfvars | awk -F'"' '{print $2}')

# Login to ECR
aws ecr get-login-password --region $AWS_REGION | \
  docker login --username AWS --password-stdin $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com

# Build & push all 3 services
for service in sara_app sara_api sara_rag; do
  cd ../$service
  docker build -t $service:latest .
  docker tag $service:latest $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$service:latest
  docker push $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$service:latest
  cd ../sara_infra
done
```

### 5. Deploy Infrastructure
```bash
# Initialize Terraform
terraform init

# Review what will be created
terraform plan

# Create all resources (~15-20 minutes)
terraform apply

# Get ALB URL
terraform output alb_dns_name
```

### 6. Test Services
```bash
ALB_URL=$(terraform output -raw alb_dns_name)
curl http://$ALB_URL                 # Should return sara_app
curl http://$ALB_URL/api/health      # Should return sara_api
curl http://$ALB_URL/rag/health      # Should return sara_rag
```

---

## 📚 For More Information

- **Full Deployment Guide:** See `README.md`
- **Step-by-Step Instructions:** See `NEXT_STEPS.md`
- **Architecture Details:** See `TERRAFORM_STRUCTURE.md`
- **Migration Overview:** See `MIGRATION_SUMMARY.md`

---

## 🆘 Troubleshooting

**Problem: Terraform init fails**
```bash
# Make sure AWS credentials are configured
aws sts get-caller-identity
```

**Problem: Docker push fails**
```bash
# Re-login to ECR
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin YOUR_ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com
```

**Problem: ECS tasks not starting**
```bash
# Check logs
aws logs tail /ecs/sara --follow
```

---

## 💰 Cost Estimation

- **DEV:** ~$70-100/month (single instance, t3.micro DB)
- **PROD:** ~$160-200/month (HA, t3.small DB)

Reduce costs by:
- Using FARGATE_SPOT for non-critical workloads (70% savings)
- Using RDS reserved instances (40% savings)

---

## 🚀 Next Steps

1. ✅ Terraform infrastructure deployed
2. ⬜ Setup CI/CD (CodePipeline, CodeBuild)
3. ⬜ Configure HTTPS/TLS on ALB
4. ⬜ Setup monitoring dashboard
5. ⬜ Implement auto-scaling policies

---

**Start with:** `terraform init && terraform plan`
