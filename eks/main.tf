# main.tf - Single On-Demand Node Group with Launch Template

locals {
  org = "ubi"
  env = var.env
}

module "eks" {
  source = "../module"

  env = var.env
  cluster-name = "${local.env}-${local.org}-${var.cluster-name}"

  # Existing VPC Configuration
  existing-vpc-id = var.existing-vpc-id
  vpc-cidr-block = var.vpc-cidr-block

  # Existing Public Subnets
  existing-public-subnet-ids = var.existing-public-subnet-ids
  existing-public-subnet-cidrs = var.existing-public-subnet-cidrs

  # Private Subnets to Create
  pri-subnet-count = var.pri-subnet-count
  pri-cidr-block = var.pri-cidr-block
  pri-availability-zone = var.pri-availability-zone
  pri-sub-name = "${local.env}-${local.org}-${var.pri-sub-name}"

  # NAT Gateway Configuration
  eip-name = "${local.env}-${local.org}-${var.eip-name}"
  ngw-name = "${local.env}-${local.org}-${var.ngw-name}"

  # Route Tables
  private-rt-name = "${local.env}-${local.org}-${var.private-rt-name}"
  public-rt-name = "${local.env}-${local.org}-${var.public-rt-name}"

  # EKS Configuration
  eks-sg = var.eks-sg
  is-eks-role-enabled = true
  is-eks-nodegroup-role-enabled = true

  # Additional Admin Roles
  additional-admin-roles = var.additional-admin-roles

  # Single On-Demand Node Group Configuration
  node-group-name = "${local.env}-${local.org}-${var.node-group-name}"
  instance-types = var.instance-types
  desired-capacity = var.desired-capacity
  min-capacity = var.min-capacity
  max-capacity = var.max-capacity
  disk-size = var.disk-size
  ami-type = var.ami-type

  # Launch Template Configuration
  launch-template-name = "${local.env}-${local.org}-${var.launch-template-name}"

  is-eks-cluster-enabled = var.is-eks-cluster-enabled
  cluster-version = var.cluster-version
  endpoint-private-access = var.endpoint-private-access
  endpoint-public-access = var.endpoint-public-access

  # Tags
  clientname = var.clientname
  projectname = var.projectname
  employeeemail = var.employeeemail
  technologyarea = var.technologyarea
  projecttechlead = var.projecttechlead

  addons = var.addons
}
