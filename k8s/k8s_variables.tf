# Variables for ConfigMap Management


variable "aws-region" {
  description = "AWS region"
  type        = string
  default     = "ap-south-1"
}

variable "cluster-name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "node-group-role-name" {
  description = "Name of the EKS node group IAM role"
  type        = string
}

variable "additional-admin-roles" {
  description = "List of additional IAM role ARNs that should have cluster admin permissions"
  type        = list(string)
  default     = []
}

# Tags
variable "clientname" {
  description = "Client name for tagging"
  type        = string
}

variable "projectname" {
  description = "Project name for tagging"
  type        = string
}

variable "employeeemail" {
  description = "Employee email for tagging"
  type        = string
}

variable "projecttechlead" {
  description = "Project tech lead for tagging"
  type        = string
}

variable "technologyarea" {
  description = "Technology area for tagging"
  type        = string
}
