# module/eks.tf - Single On-Demand Node Group with Launch Template

# EKS Cluster
resource "aws_eks_cluster" "eks" {
  count   = var.is-eks-cluster-enabled ? 1 : 0
  name    = var.cluster-name
  role_arn = aws_iam_role.eks-cluster-role[count.index].arn
  version = var.cluster-version

  vpc_config {
    subnet_ids              = aws_subnet.private-subnet[*].id  # Use created private subnets
    endpoint_private_access = var.endpoint-private-access
    endpoint_public_access  = var.endpoint-public-access
    security_group_ids      = [aws_security_group.eks-cluster-sg.id]
  }

  access_config {
    authentication_mode                         = "API_AND_CONFIG_MAP"
    bootstrap_cluster_creator_admin_permissions = true
  }

  tags = {
    ResourceName      = var.cluster-name
    Env               = var.env
    ClientName        = var.clientname
    ProjectName       = var.projectname
    EmployeeEmail     = var.employeeemail
    TechnologyArea    = var.technologyarea
    ProjectTechLead   = var.projecttechlead
  }

  depends_on = [
    aws_subnet.private-subnet,
    aws_route_table_association.private-rt-association
  ]
}

# OIDC Provider for EKS
resource "aws_iam_openid_connect_provider" "eks-oidc" {
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.eks-certificate.certificates[0].sha1_fingerprint]
  url             = data.tls_certificate.eks-certificate.url
}

# Launch Template for EKS Nodes with Mandatory Tags
resource "aws_launch_template" "eks-node-launch-template" {
  name = var.launch-template-name

  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      volume_size = var.disk-size
      volume_type = "gp3"
      encrypted   = true
      delete_on_termination = true
    }
  }

  vpc_security_group_ids = [aws_security_group.eks-cluster-sg.id]

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name              = var.node-group-name
      ResourceName      = var.node-group-name
      Env               = var.env
      ClientName        = var.clientname
      ProjectName       = var.projectname
      EmployeeEmail     = var.employeeemail
      TechnologyArea    = var.technologyarea
      ProjectTechLead   = var.projecttechlead
      "kubernetes.io/cluster/${var.cluster-name}" = "owned"
      NodeGroup         = var.node-group-name
    }
  }

  tag_specifications {
    resource_type = "volume"
    tags = {
      Name              = "${var.node-group-name}-volume"
      ResourceName      = "${var.node-group-name}-volume"
      Env               = var.env
      ClientName        = var.clientname
      ProjectName       = var.projectname
      EmployeeEmail     = var.employeeemail
      TechnologyArea    = var.technologyarea
      ProjectTechLead   = var.projecttechlead
    }
  }

  tag_specifications {
    resource_type = "network-interface"
    tags = {
      Name              = "${var.node-group-name}-eni"
      ResourceName      = "${var.node-group-name}-eni"
      Env               = var.env
      ClientName        = var.clientname
      ProjectName       = var.projectname
      EmployeeEmail     = var.employeeemail
      TechnologyArea    = var.technologyarea
      ProjectTechLead   = var.projecttechlead
    }
  }

  tags = {
    Name              = var.launch-template-name
    ResourceName      = var.launch-template-name
    Env               = var.env
    ClientName        = var.clientname
    ProjectName       = var.projectname
    EmployeeEmail     = var.employeeemail
    TechnologyArea    = var.technologyarea
    ProjectTechLead   = var.projecttechlead
  }
}

# Single On-demand Node Group with Launch Template
resource "aws_eks_node_group" "ondemand-node" {
  cluster_name    = aws_eks_cluster.eks[0].name
  node_group_name = var.node-group-name
  node_role_arn   = aws_iam_role.eks-nodegroup-role[0].arn

  scaling_config {
    desired_size = var.desired-capacity
    min_size     = var.min-capacity
    max_size     = var.max-capacity
  }

  subnet_ids      = aws_subnet.private-subnet[*].id  # Use created private subnets
  instance_types  = var.instance-types
  capacity_type   = "ON_DEMAND"
  ami_type        = var.ami-type

  # Use Launch Template
  launch_template {
    id      = aws_launch_template.eks-node-launch-template.id
    version = aws_launch_template.eks-node-launch-template.latest_version
  }

  labels = {
    nodegroup-type = "ondemand"
    environment    = var.env
  }

  update_config {
    max_unavailable_percentage = 25
  }

  tags = {
    Name            = var.node-group-name
    ResourceName    = var.node-group-name
    Env             = var.env
    ClientName      = var.clientname
    ProjectName     = var.projectname
    EmployeeEmail   = var.employeeemail
    TechnologyArea  = var.technologyarea
    ProjectTechLead = var.projecttechlead
  }

  depends_on = [
    aws_eks_cluster.eks,
    aws_subnet.private-subnet,
    aws_route_table_association.private-rt-association,
    aws_launch_template.eks-node-launch-template
  ]
}

# EKS Add-ons (Updated dependency to single node group)
resource "aws_eks_addon" "eks-addons" {
  for_each = { for idx, addon in var.addons : idx => addon }

  cluster_name  = aws_eks_cluster.eks[0].name
  addon_name    = each.value.name
  addon_version = each.value.version

  depends_on = [
    aws_eks_node_group.ondemand-node
  ]
}
