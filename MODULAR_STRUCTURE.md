# Modular Terraform Architecture

## Directory Structure

```
sara_infra/
├── Root Configuration Files
│   ├── providers.tf          # AWS provider setup
│   ├── variables.tf          # Root variables (passed to modules)
│   ├── outputs.tf            # Aggregated module outputs
│   ├── main.tf               # Module instantiation
│   └── terraform.tfvars      # Variable values (Git-ignored)
│
├── Documentation
│   ├── README.md
│   ├── NEXT_STEPS.md
│   ├── QUICK_START.md
│   ├── MIGRATION_SUMMARY.md
│   └── MODULAR_STRUCTURE.md  (this file)
│
└── modules/                  # Reusable components
    ├── vpc/                  # VPC infrastructure
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    │
    ├── security/             # Security Groups
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    │
    ├── iam/                  # IAM Roles & Policies
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    │
    ├── ecr/                  # ECR Repositories
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    │
    ├── rds/                  # RDS PostgreSQL
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    │
    ├── efs/                  # EFS for Neo4j
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    │
    ├── alb/                  # Application Load Balancer
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    │
    └── ecs/                  # ECS Cluster & Services
        ├── main.tf
        ├── variables.tf
        └── outputs.tf
```

## Module Responsibilities

### 1. **vpc** - Network Infrastructure
**What it creates:**
- AWS VPC with configurable CIDR
- Public subnets (for ALB)
- Private subnets (for ECS, RDS, Neo4j)
- Internet Gateway
- NAT Gateways (one per AZ for HA)
- Route tables (public & private)

**Inputs:** project_name, environment, CIDR blocks, AZs, tags  
**Outputs:** vpc_id, public_subnet_ids, private_subnet_ids, nat_gateway_ids

### 2. **security** - Firewall Rules
**What it creates:**
- ALB security group (ports 80, 443)
- ECS tasks security group (from ALB, inter-task)
- RDS security group (port 5432 from ECS)
- Neo4j security group (ports 7687, 7474 from ECS)
- EFS security group (NFS port 2049 from ECS)

**Inputs:** vpc_id, project_name, environment, neo4j_port, tags  
**Outputs:** 5 security group IDs

### 3. **iam** - Access Control
**What it creates:**
- ECS task execution role (pull images, logging, secrets)
- ECS task role (runtime permissions)
- 4 IAM policies (ECR, Secrets Manager, SSM, CloudWatch)

**Inputs:** project_name, environment, aws_region, tags  
**Outputs:** execution_role_arn, execution_role_name, task_role_arn, task_role_name

### 4. **ecr** - Container Registry
**What it creates:**
- 3 ECR repositories (sara-app, sara-api, sara-rag)
- Lifecycle policies (auto-cleanup old untagged images)
- Image scanning enabled
- AES256 encryption

**Inputs:** project_name, environment, ecr_image_tag_mutability, tags  
**Outputs:** sara_app_repository_url, sara_api_repository_url, sara_rag_repository_url

### 5. **rds** - PostgreSQL Database
**What it creates:**
- DB parameter group (pgvector extension enabled)
- DB subnet group
- RDS PostgreSQL instance (15.4)
- Random master password
- Secrets Manager secret (password storage)
- SSM Parameter (connection string)

**Inputs:** project_name, environment, private_subnets, rds_sg_id, instance class, storage, backup retention, tags  
**Outputs:** rds_endpoint, rds_address, rds_port, rds_database_name, rds_username, rds_password_secret_arn, rds_connection_string_parameter

### 6. **efs** - File System
**What it creates:**
- EFS file system (encrypted)
- Access Point for Neo4j data (/neo4j/data)
- Access Point for Neo4j logs (/neo4j/logs)
- Mount targets (one per AZ for HA)

**Inputs:** project_name, environment, private_subnets, efs_sg_id, performance_mode, throughput_mode, tags  
**Outputs:** efs_file_system_id, efs_mount_target_ids, neo4j_data_access_point_id, neo4j_logs_access_point_id

### 7. **alb** - Load Balancer
**What it creates:**
- Application Load Balancer (public subnets)
- Target group for sara_app (port 3000)
- Target group for sara_api (port 8000)
- Target group for sara_rag (port 8001)
- Listener on port 80 (HTTP)
- Listener rules (path-based routing):
  - / → sara_app
  - /api/* → sara_api
  - /rag/* → sara_rag

**Inputs:** project_name, environment, vpc_id, public_subnets, alb_sg_id, container ports, tags  
**Outputs:** alb_id, alb_arn, alb_dns_name, 3 target_group_arns

### 8. **ecs** - Container Orchestration
**What it creates:**
- CloudWatch Log Group (/ecs/sara)
- ECS Cluster (with Container Insights)
- Cluster capacity providers (FARGATE + FARGATE_SPOT)
- 4 Task Definitions:
  - sara_app (3000)
  - sara_api (8000)
  - sara_rag (8001)
  - neo4j (7687, 7474)
- 4 ECS Services (3 with ALB, 1 internal)
- Random Neo4j password
- Secrets Manager secret for Neo4j

**Inputs:** ALL configuration (see ecs/variables.tf)  
**Outputs:** ecs_cluster_name, ecs_cluster_arn, 4 service names, neo4j_password_secret_arn

## Data Flow (Module Dependencies)

```
providers.tf, variables.tf
    ↓
main.tf (orchestration layer)
    ├─→ module.vpc (creates VPC, subnets)
    ├─→ module.security (uses vpc.vpc_id)
    ├─→ module.iam (independent)
    ├─→ module.ecr (independent)
    ├─→ module.rds (uses vpc.private_subnets + security.rds_sg_id)
    ├─→ module.efs (uses vpc.private_subnets + security.efs_sg_id)
    ├─→ module.alb (uses vpc.public_subnets + security.alb_sg_id)
    └─→ module.ecs (uses all module outputs)
    ↓
outputs.tf (aggregates all module outputs)
```

## Key Design Principles

✅ **Single Responsibility:** Each module handles one domain (networking, security, storage, etc.)  
✅ **Reusability:** Modules can be used for dev, staging, prod by changing variables  
✅ **Composability:** main.tf orchestrates modules, making it easy to understand architecture  
✅ **Testability:** Each module can be tested independently  
✅ **Maintainability:** Changes in one module don't affect others (loose coupling)  
✅ **Scalability:** Easy to add new services (create new module, wire in main.tf)

## Usage Example

### Deploy all infrastructure:
```bash
terraform init
terraform plan
terraform apply
```

### Deploy only VPC + Security:
```bash
terraform apply -target=module.vpc -target=module.security
```

### Update only ECS services:
```bash
terraform apply -target=module.ecs
```

### Destroy only RDS:
```bash
terraform destroy -target=module.rds
```

## Module Customization

### To add a new service to ECS:
1. Add variable in `modules/ecs/variables.tf`
2. Add resource in `modules/ecs/main.tf`
3. Add output in `modules/ecs/outputs.tf`
4. Pass variable from `main.tf`

### To change RDS configuration:
1. Modify variables in `main.tf` (terraform.tfvars)
2. Changes propagate automatically to `module.rds`

### To add new security group:
1. Add resource in `modules/security/main.tf`
2. Add output in `modules/security/outputs.tf`
3. Reference in other modules via `module.security.<output>`

## Deployment Workflow

```
1. Configure variables.tf / terraform.tfvars
   ↓
2. terraform init
   ↓
3. terraform plan → review infrastructure
   ↓
4. terraform apply → creates modules in dependency order
   ↓
5. terraform output → access service URLs
   ↓
6. Test deployments
   ↓
7. terraform apply/destroy → iterate
```

## Best Practices Applied

✅ No hardcoded values (all parameterized)  
✅ Consistent naming conventions  
✅ Descriptive variable/output names  
✅ Clear resource tags  
✅ Security groups with least privilege  
✅ No public RDS/ECS access  
✅ Secrets in Secrets Manager (not in code)  
✅ Multi-AZ for high availability  
✅ Encrypted storage (RDS, EFS)  
✅ CloudWatch logging enabled  

## Future Enhancements

- Create dev/ and prod/ subdirectories with environment-specific tfvars
- Add auto-scaling policies module
- Add monitoring/alarms module  
- Add backup/restore module
- Create Terraform modules registry for reuse across projects
