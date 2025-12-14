# module/variables.tf 

variable "cluster-name" {}
variable "env" {}

# Existing VPC Configuration
variable "existing-vpc-id" {
  description = "ID of the existing default VPC"
  type        = string
}

variable "vpc-cidr-block" {
  description = "CIDR block of the existing VPC"
  type        = string
}

# Existing Public Subnets
variable "existing-public-subnet-ids" {
  description = "List of existing public subnet IDs"
  type        = list(string)
}

variable "existing-public-subnet-cidrs" {
  description = "List of existing public subnet CIDR blocks"
  type        = list(string)
}

# Private Subnets to Create
variable "pri-subnet-count" {
  description = "Number of private subnets to create"
  type        = number
}

variable "pri-cidr-block" {
  description = "List of CIDR blocks for private subnets"
  type        = list(string)
}

variable "pri-availability-zone" {
  description = "List of availability zones for private subnets"
  type        = list(string)
}

variable "pri-sub-name" {
  description = "Name prefix for private subnets"
  type        = string
}

# NAT Gateway Configuration
variable "eip-name" {
  description = "Name for Elastic IP"
  type        = string
}

variable "ngw-name" {
  description = "Name for NAT Gateway"
  type        = string
}

# Route Tables
variable "private-rt-name" {
  description = "Name for private route table"
  type        = string
}

variable "public-rt-name" {
  description = "Name for public route table"
  type        = string
}

variable "eks-sg" {}

# IAM
variable "is-eks-role-enabled" {
  type = bool
}
variable "is-eks-nodegroup-role-enabled" {
  type = bool
}

# EKS Configuration
variable "is-eks-cluster-enabled" {}
variable "cluster-version" {}
variable "endpoint-private-access" {}
variable "endpoint-public-access" {}

variable "addons" {
  type = list(object({
    name    = string
    version = string
  }))
}

# Additional Admin Roles
variable "additional-admin-roles" {
  description = "List of additional IAM role ARNs that should have cluster admin permissions"
  type        = list(string)
  default     = []
}

# Single Node Group Configuration
variable "node-group-name" {
  description = "Name for the EKS node group"
  type        = string
}

variable "instance-types" {
  description = "List of instance types for the node group"
  type        = list(string)
}

variable "desired-capacity" {
  description = "Desired number of nodes"
  type        = number
}

variable "min-capacity" {
  description = "Minimum number of nodes"
  type        = number
}

variable "max-capacity" {
  description = "Maximum number of nodes"
  type        = number
}

variable "disk-size" {
  description = "Disk size for worker nodes in GB"
  type        = number
}

variable "ami-type" {
  description = "AMI type for EKS nodes"
  type        = string
}

# Launch Template Configuration
variable "launch-template-name" {
  description = "Name for the launch template"
  type        = string
}

# Tags
variable "clientname" {}
variable "projectname" {}
variable "employeeemail" {}
variable "projecttechlead" {}
variable "technologyarea" {}
