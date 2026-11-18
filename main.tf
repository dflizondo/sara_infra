terraform {
  required_version = ">= 1.0.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1" # Puedes cambiarla a tu región preferida (ej. us-west-2, sa-east-1)
}

# -----------------------------------------------------------------------------
# 1. RED (VPC, Subnet e Internet Gateway)
# -----------------------------------------------------------------------------
resource "aws_vpc" "sara_vpc" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "sara-vpc"
  }
}

resource "aws_subnet" "sara_subnet" {
  vpc_id                  = aws_vpc.sara_vpc.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true

  tags = {
    Name = "sara-subnet-public"
  }
}

resource "aws_internet_gateway" "sara_igw" {
  vpc_id = aws_vpc.sara_vpc.id

  tags = {
    Name = "sara-igw"
  }
}

resource "aws_route_table" "sara_rt" {
  vpc_id = aws_vpc.sara_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.sara_igw.id
  }

  tags = {
    Name = "sara-route-table"
  }
}

resource "aws_route_table_association" "sara_rta" {
  subnet_id      = aws_subnet.sara_subnet.id
  route_table_id = aws_route_table.sara_rt.id
}

# -----------------------------------------------------------------------------
# 2. SEGURIDAD (Firewall / Security Group)
# -----------------------------------------------------------------------------
resource "aws_security_group" "sara_sg" {
  name        = "sara-sg-server"
  description = "Permitir trafico SSH, HTTP y puertos de la app"
  vpc_id      = aws_vpc.sara_vpc.id

  # SSH para administrar la maquina
  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # Recomendacion: cámbialo a tu IP estricta en producción ("TU_IP/32")
  }

  # Puerto HTTP general (Frontend / Nginx / Traefik si usas)
  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Puerto HTTPS
  ingress {
    description = "HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Si expones tu API directamente (ej. puerto 8000 o 3000)
  ingress {
    description = "Custom App Ports"
    from_port   = 3000
    to_port     = 9000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Salida libre a internet (para descargar paquetes, dependencias, etc.)
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "sara-security-group"
  }
}

# -----------------------------------------------------------------------------
# 3. SERVIDOR (Instancia EC2 con Docker preinstalado)
# -----------------------------------------------------------------------------
data "aws_ami" "ubuntu" {
  most_recent = true
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
  aws_owners = ["099720109477"] # Canonical
}

resource "aws_instance" "sara_server" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t3.medium" # Recomendado por Neo4j y RAG (pgvector requiere un poco de RAM)
  subnet_id                   = aws_subnet.sara_subnet.id
  vpc_security_group_ids      = [aws_security_group.sara_sg.id]
  associate_public_ip_address = true

  # Script de automatización que corre al encender la máquina por primera vez
  user_data = <<-EOF
              #!/bin/bash
              apt-get update -y
              apt-get install -y apt-transport-https ca-certificates curl software-properties-common git
              
              # Instalar Docker oficial
              curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
              echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" > /etc/apt/sources.list.d/docker.list
              apt-get update -y
              apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
              
              # Dar permisos al usuario ubuntu para usar docker sin sudo
              usermod -aG docker ubuntu
              EOF

  tags = {
    Name = "sara-production-server"
  }
}