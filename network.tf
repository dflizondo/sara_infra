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
