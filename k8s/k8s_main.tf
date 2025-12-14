# AWS Auth ConfigMap Management

# Data sources to get EKS cluster information
data "aws_eks_cluster" "cluster" {
  name = var.cluster-name
}

data "aws_iam_role" "node_group_role" {
  name = var.node-group-role-name
}

# Data source to get the current aws-auth ConfigMap
data "kubernetes_config_map_v1" "aws_auth" {
  metadata {
    name      = "aws-auth"
    namespace = "kube-system"
  }
}

# AWS Auth ConfigMap with additional admin roles
resource "kubernetes_config_map_v1_data" "aws_auth" {
  metadata {
    name      = "aws-auth"
    namespace = "kube-system"
  }

  data = {
    mapRoles = yamlencode(concat(
      # EKS node group role
      [{
        rolearn  = data.aws_iam_role.node_group_role.arn
        username = "system:node:{{EC2PrivateDNSName}}"
        groups   = ["system:bootstrappers", "system:nodes"]
      }],
      # Additional admin roles
      [for role_arn in var.additional-admin-roles : {
        rolearn  = role_arn
        username = "admin:{{SessionName}}"
        groups   = ["system:masters"]
      }]
    ))
  }

  force = true
}
