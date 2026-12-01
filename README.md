# Sara System - Terraform Infrastructure on AWS

Production-grade Infrastructure as Code for deploying sara_system on AWS using ECS Fargate, managed PostgreSQL (RDS), and Neo4j.

## 🏗️ Architecture Overview

```
┌────────────────────────────────────────────────────────┐
│                   AWS VPC (10.0.0.0/16)               │
├────────────────────────────────────────────────────────┤
│                                                        │
│  ┌──────────────────────────────────────────────────┐ │
│  │          Public Subnets (ALB)                    │ │
│  │  - Application Load Balancer                    │ │
│  │  - Routes: / (app), /api, /rag                  │ │
│  └──────────────────────────────────────────────────┘ │
│                       │                                │
│  ┌────────────────────┼─────────────────────────────┐ │
│  │     Private Subnets (ECS, Databases)            │ │
│  │                    │                            │ │
│  │  ┌──────┐  ┌──────┴──────┐  ┌──────┐          │ │
│  │  │ App  │  │   API       │  │ RAG  │          │ │
│  │  └──────┘  └─────────────┘  └──────┘          │ │
│  │  (Fargate) (Fargate)       (Fargate)          │ │
│  │                                               │ │
│  │  ┌────────────────────────────────────────┐  │ │
│  │  │ PostgreSQL RDS (pgvector)              │  │ │
│  │  └────────────────────────────────────────┘  │ │
│  │                                               │ │
│  │  ┌────────────────────────────────────────┐  │ │
│  │  │ Neo4j (ECS + EFS Persistence)         │  │ │
│  │  └────────────────────────────────────────┘  │ │
│  └────────────────────────────────────────────────┘ │
│                                                        │
└────────────────────────────────────────────────────────┘

Additional Services:
- ECR: Private image registries (sara-app, sara-api, sara-rag)
- Secrets Manager: Secure credential storage
- CloudWatch Logs: Centralized container logging
```

## 📦 Module Structure

```
modules/
├── vpc/      - VPC, subnets, NAT Gateways, routing
├── security/ - 5 security groups with least privilege rules
├── iam/      - ECS task roles and policies
├── ecr/      - 3 private container registries
├── rds/      - PostgreSQL 15 with pgvector
├── efs/      - Persistent storage for Neo4j
├── alb/      - Application Load Balancer with path routing
└── ecs/      - ECS cluster + 4 services
```

Each module follows the standard pattern:
- `variables.tf` - Input contract
- `main.tf` - Resource definitions
- `outputs.tf` - Output contract

## 🚀 Quick Start

### Prerequisites
- AWS account with appropriate IAM permissions
- Terraform >= 1.0.0
- AWS CLI configured with `terraform-profile`
- Docker (for building container images)

### 1. Configure Variables
```bash
cd sara_infra
# Edit terraform.tfvars with your values
# Key settings:
# - aws_region: AWS region
# - environment: dev, staging, or prod
# - rds_instance_class: db.t3.micro (dev), db.t3.small+ (prod)
# - app_desired_count: 1 (dev), 2-3 (prod HA)
```

### 2. Build & Push Docker Images
```bash
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text --profile terraform-profile)
AWS_REGION=$(grep "aws_region" terraform.tfvars | awk -F'"' '{print $2}')

# Login to ECR
aws ecr get-login-password --region $AWS_REGION --profile terraform-profile | \
  docker login --username AWS --password-stdin $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com

# Build and push each service
for service in sara_app sara_api sara_rag; do
  cd ../$service
  docker build -t $service:latest .
  docker tag $service:latest $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$service:latest
  docker push $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$service:latest
  cd ../sara_infra
done
```

### 3. Deploy Infrastructure
```bash
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

### 4. Verify Deployment
```bash
# Get ALB URL
terraform output -raw alb_dns_name

# Test services
ALB_URL=$(terraform output -raw alb_dns_name)
curl http://$ALB_URL                # sara_app
curl http://$ALB_URL/api/health     # sara_api
curl http://$ALB_URL/rag/health     # sara_rag
```

## 📝 Configuration

Edit `terraform.tfvars`:

**Development:**
```hcl
environment         = "dev"
app_desired_count   = 1
rds_instance_class  = "db.t3.micro"
app_cpu             = 256
app_memory          = 512
```

**Production:**
```hcl
environment         = "prod"
app_desired_count   = 3
rds_instance_class  = "db.t3.small"
app_cpu             = 512
app_memory          = 1024
```

## 📊 Resource Summary

| Component | Count | Details |
|-----------|-------|---------|
| VPC & Networking | 11 | VPC, 4 subnets, IGW, NAT, routing |
| Security Groups | 5 | ALB, ECS tasks, RDS, Neo4j, EFS |
| IAM | 2 roles | Execution role + task role |
| ECR | 3 repos | sara-app, sara-api, sara-rag |
| ECS | 4 services | app (3000), api (8000), rag (8001), neo4j |
| Databases | 2 | PostgreSQL 15 + Neo4j |
| Storage | 2 | RDS + EFS |
| **Total** | **~50** | Production-grade infrastructure |

## 🔐 Security Features

✅ **Secrets Management:**
- RDS & Neo4j passwords in AWS Secrets Manager
- IAM task roles with least privilege

✅ **Network Security:**
- ECS tasks in private subnets (no direct internet)
- RDS in private subnet (no public access)
- Security groups with restrictive ingress rules

✅ **Data Protection:**
- Encrypted RDS storage
- Encrypted EFS
- Encrypted ECR images

✅ **Monitoring:**
- CloudWatch Logs (all containers)
- Container Insights enabled
- Health checks on ALB targets

## 📡 Networking

**Public Access:**
- ALB on port 80 (HTTP)
- Path-based routing:
  - `/` → sara_app (3000)
  - `/api/*` → sara_api (8000)
  - `/rag/*` → sara_rag (8001)

**Internal Communication:**
- ECS tasks communicate via private subnets
- RDS accessible only from ECS security group
- Neo4j accessible via internal service endpoint

## 💰 Cost Estimation

**Development (single instance):**
- ECS: $5-10/month
- RDS db.t3.micro: $15-30/month (or free tier)
- NAT: $32/month
- ALB: $15/month
- **Total: ~$70-100/month**

**Production (HA):**
- ECS (3x): $20-30/month
- RDS Multi-AZ: $60-80/month
- NAT (2x): $64/month
- ALB: $15/month
- **Total: ~$160-200/month**

**Cost Optimization:**
- Use FARGATE_SPOT for non-critical workloads (70% savings)
- Use RDS reserved instances (40% savings)
- Scale down dev environment when not in use

## 📋 Operations

### View Logs
```bash
aws logs tail /ecs/sara --follow --profile terraform-profile
```

### Connect to PostgreSQL
```bash
RDS_HOST=$(terraform output -raw rds_address)
psql -h $RDS_HOST -U sara_admin -d sara_db
```

### Update Service
```bash
# After pushing new image to ECR
aws ecs update-service \
  --cluster sara-cluster-dev \
  --service sara-app-service \
  --force-new-deployment \
  --profile terraform-profile
```

### Destroy Infrastructure
```bash
# Backup RDS first (optional)
aws rds create-db-snapshot \
  --db-instance-identifier sara-postgres-dev \
  --db-snapshot-identifier sara-postgres-dev-backup \
  --profile terraform-profile

# Destroy all resources
terraform destroy
```

## 🔧 Customization

### Add New Service
1. Add ECR repository in `modules/ecr/main.tf`
2. Add security group in `modules/security/main.tf`
3. Add task definition in `modules/ecs/main.tf`
4. Add ALB target group in `modules/alb/main.tf`
5. Update routing rules in `modules/alb/main.tf`

### Change Database
1. Modify `modules/rds/main.tf` resource configuration
2. Update `terraform.tfvars` variables
3. Run `terraform apply`

### Scale Infrastructure
- Increase `app_desired_count` for horizontal scaling
- Increase `app_cpu` and `app_memory` for vertical scaling
- Change `rds_instance_class` to larger class for database scaling

## 📚 Documentation

- **MODULAR_STRUCTURE.md** - Detailed module architecture
- **QUICK_START.md** - Step-by-step deployment
- **variables.tf** - All configuration parameters with descriptions
- **terraform.tfvars.example** - Example configuration template

## 🐛 Troubleshooting

**ECS tasks not starting:**
```bash
aws ecs describe-tasks \
  --cluster sara-cluster-dev \
  --tasks <task-arn> \
  --profile terraform-profile
```

**ALB targets unhealthy:**
- Check security group allows traffic from ALB
- Verify container listening on correct port
- Check CloudWatch logs for container errors

**RDS connection refused:**
- Verify security group rule allows ECS security group
- Confirm RDS is in private subnet
- Check password in Secrets Manager

## 🚀 Next Steps

1. ✅ Deploy infrastructure
2. ⬜ Setup CI/CD pipeline (CodePipeline → ECR → ECS)
3. ⬜ Configure HTTPS/TLS on ALB
4. ⬜ Implement auto-scaling policies
5. ⬜ Setup monitoring dashboard
6. ⬜ Configure backups and disaster recovery

## 📖 Reference

- [AWS ECS Fargate](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/launch_types.html)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/)
- [PostgreSQL pgvector](https://github.com/pgvector/pgvector)
- [Neo4j on Docker](https://neo4j.com/developer/docker/)

---

**Terraform Profile:** `terraform-profile`  
**AWS Region:** `us-east-1` (configurable)  
**Environment:** Development (configurable: dev, staging, prod)
