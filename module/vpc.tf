# module/vpc.tf - Hybrid Approach: Existing VPC + New Private Subnets

locals {
  cluster-name = var.cluster-name
}

# Data source to reference existing VPC
data "aws_vpc" "existing_vpc" {
  id = var.existing-vpc-id
}

# Data source to reference existing public subnets
data "aws_subnet" "existing_public_subnets" {
  count = length(var.existing-public-subnet-ids)
  id    = var.existing-public-subnet-ids[count.index]
}

# Data source to get existing Internet Gateway
data "aws_internet_gateway" "existing_igw" {
  filter {
    name   = "attachment.vpc-id"
    values = [data.aws_vpc.existing_vpc.id]
  }
}

# Data source to get existing default route table (public)
data "aws_route_table" "existing_public_rt" {
  vpc_id = data.aws_vpc.existing_vpc.id

  filter {
    name   = "association.main"
    values = ["true"]
  }
}

# Create Private Subnets
resource "aws_subnet" "private-subnet" {
  count = var.pri-subnet-count

  vpc_id            = data.aws_vpc.existing_vpc.id
  cidr_block        = element(var.pri-cidr-block, count.index)
  availability_zone = element(var.pri-availability-zone, count.index)

  map_public_ip_on_launch = false

  tags = {
    Name                                          = "${var.pri-sub-name}-${count.index + 1}"
    ResourceName                                  = "${var.pri-sub-name}-${count.index + 1}"
    Env                                           = var.env
    "kubernetes.io/cluster/${local.cluster-name}" = "owned"
    "kubernetes.io/role/internal-elb"             = "1"
    ClientName                                    = var.clientname
    ProjectName                                   = var.projectname
    EmployeeEmail                                 = var.employeeemail
    TechnologyArea                                = var.technologyarea
    ProjectTechLead                               = var.projecttechlead
  }
}

# Create Elastic IP for NAT Gateway
resource "aws_eip" "ngw-eip" {
  domain = "vpc"

  tags = {
    Name            = var.eip-name
    ResourceName    = var.eip-name
    ClientName      = var.clientname
    ProjectName     = var.projectname
    EmployeeEmail   = var.employeeemail
    TechnologyArea  = var.technologyarea
    ProjectTechLead = var.projecttechlead
  }

  depends_on = [data.aws_vpc.existing_vpc]
}

# Create NAT Gateway in first public subnet
resource "aws_nat_gateway" "ngw" {
  allocation_id = aws_eip.ngw-eip.id
  subnet_id     = var.existing-public-subnet-ids[0]  # Use first public subnet

  tags = {
    Name            = var.ngw-name
    ResourceName    = var.ngw-name
    ClientName      = var.clientname
    ProjectName     = var.projectname
    EmployeeEmail   = var.employeeemail
    TechnologyArea  = var.technologyarea
    ProjectTechLead = var.projecttechlead
  }

  depends_on = [aws_eip.ngw-eip]
}

# Create Private Route Table
resource "aws_route_table" "private-rt" {
  vpc_id = data.aws_vpc.existing_vpc.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.ngw.id
  }

  tags = {
    Name            = var.private-rt-name
    ResourceName    = var.private-rt-name
    Env             = var.env
    ClientName      = var.clientname
    ProjectName     = var.projectname
    EmployeeEmail   = var.employeeemail
    TechnologyArea  = var.technologyarea
    ProjectTechLead = var.projecttechlead
  }

  depends_on = [aws_nat_gateway.ngw]
}

# Associate Private Subnets with Private Route Table
resource "aws_route_table_association" "private-rt-association" {
  count = var.pri-subnet-count

  route_table_id = aws_route_table.private-rt.id
  subnet_id      = aws_subnet.private-subnet[count.index].id

  depends_on = [aws_subnet.private-subnet, aws_route_table.private-rt]
}

# Associate Existing Public Subnets with existing Public Route Table
resource "aws_route_table_association" "public-rt-association" {
  count = length(var.existing-public-subnet-ids)

  route_table_id = data.aws_route_table.existing_public_rt.id
  subnet_id      = var.existing-public-subnet-ids[count.index]
}

# Security Group for EKS Cluster
resource "aws_security_group" "eks-cluster-sg" {
  name        = var.eks-sg
  description = "Security group for EKS cluster"
  vpc_id      = data.aws_vpc.existing_vpc.id

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]  # Consider restricting this to specific IP ranges
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name              = var.eks-sg
    ResourceName      = var.eks-sg
    ClientName        = var.clientname
    ProjectName       = var.projectname
    EmployeeEmail     = var.employeeemail
    TechnologyArea    = var.technologyarea
    ProjectTechLead   = var.projecttechlead
  }
}

# Output the VPC and subnet information for reference
output "vpc_id" {
  value = data.aws_vpc.existing_vpc.id
}

output "existing_public_subnets" {
  value = var.existing-public-subnet-ids
}

output "created_private_subnets" {
  value = aws_subnet.private-subnet[*].id
}

output "nat_gateway_id" {
  value = aws_nat_gateway.ngw.id
}

output "private_route_table_id" {
  value = aws_route_table.private-rt.id
}
