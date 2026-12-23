module "vpc" {
  source = "./modules/vpc"

  project_name         = var.project_name
  environment          = var.environment
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  availability_zones   = var.availability_zones
  tags                 = var.tags
}

module "security" {
  source = "./modules/security"

  project_name = var.project_name
  environment  = var.environment
  vpc_id       = module.vpc.vpc_id
  neo4j_port   = var.neo4j_port
  tags         = var.tags
}

module "iam" {
  source = "./modules/iam"

  project_name = var.project_name
  environment  = var.environment
  aws_region   = var.aws_region
  tags         = var.tags
}

module "ecr" {
  source = "./modules/ecr"

  project_name             = var.project_name
  environment              = var.environment
  ecr_image_tag_mutability = var.ecr_image_tag_mutability
  tags                     = var.tags
}

module "rds" {
  source = "./modules/rds"

  project_name              = var.project_name
  environment               = var.environment
  aws_region                = var.aws_region
  private_subnet_ids        = module.vpc.private_subnet_ids
  rds_security_group_id     = module.security.rds_security_group_id
  rds_engine_version        = var.rds_engine_version
  rds_instance_class        = var.rds_instance_class
  rds_allocated_storage     = var.rds_allocated_storage
  rds_database_name         = var.rds_database_name
  rds_username              = var.rds_username
  rds_backup_retention_days = var.rds_backup_retention_days
  tags                      = var.tags
}

module "efs" {
  source = "./modules/efs"

  project_name          = var.project_name
  environment           = var.environment
  private_subnet_ids    = module.vpc.private_subnet_ids
  efs_security_group_id = module.security.efs_security_group_id
  efs_performance_mode  = var.efs_performance_mode
  efs_throughput_mode   = var.efs_throughput_mode
  tags                  = var.tags
}

module "alb" {
  source = "./modules/alb"

  project_name                = var.project_name
  environment                 = var.environment
  vpc_id                      = module.vpc.vpc_id
  public_subnet_ids           = module.vpc.public_subnet_ids
  alb_security_group_id       = module.security.alb_security_group_id
  container_port_app          = var.container_port_app
  container_port_api          = var.container_port_api
  container_port_rag          = var.container_port_rag
  private_subnet_ids          = module.vpc.private_subnet_ids
  neo4j_alb_security_group_id = module.security.neo4j_alb_security_group_id
  tags                        = var.tags
}

module "ecs" {
  source = "./modules/ecs"

  project_name                = var.project_name
  environment                 = var.environment
  aws_region                  = var.aws_region
  private_subnet_ids          = module.vpc.private_subnet_ids
  ecs_tasks_security_group_id = module.security.ecs_tasks_security_group_id
  neo4j_security_group_id     = module.security.neo4j_security_group_id
  neo4j_target_group_arn      = module.alb.neo4j_target_group_arn
  neo4j_alb_dns_name          = module.alb.neo4j_alb_dns_name
  neo4j_http_port             = 7474
  sara_app_target_group_arn   = module.alb.sara_app_target_group_arn
  sara_api_target_group_arn   = module.alb.sara_api_target_group_arn
  sara_rag_target_group_arn   = module.alb.sara_rag_target_group_arn
  ecs_task_execution_role_arn = module.iam.ecs_task_execution_role_arn
  ecs_task_role_arn           = module.iam.ecs_task_role_arn
  sara_app_repository_url     = module.ecr.sara_app_repository_url
  sara_api_repository_url     = module.ecr.sara_api_repository_url
  sara_rag_repository_url     = module.ecr.sara_rag_repository_url
  rds_address                 = module.rds.rds_address
  rds_database_name           = module.rds.rds_database_name
  rds_username                = module.rds.rds_username
  rds_password_secret_arn     = module.rds.rds_password_secret_arn
  efs_file_system_id          = module.efs.efs_file_system_id
  neo4j_data_access_point_id  = module.efs.neo4j_data_access_point_id
  neo4j_logs_access_point_id  = module.efs.neo4j_logs_access_point_id
  alb_dns_name                = module.alb.alb_dns_name
  container_port_app          = var.container_port_app
  container_port_api          = var.container_port_api
  container_port_rag          = var.container_port_rag
  neo4j_port                  = var.neo4j_port
  app_cpu                     = var.app_cpu
  app_memory                  = var.app_memory
  app_desired_count           = var.app_desired_count
  neo4j_cpu                   = var.neo4j_cpu
  neo4j_memory                = var.neo4j_memory
  tags                        = var.tags
  rag_docs_path               = var.rag_docs_path
}
