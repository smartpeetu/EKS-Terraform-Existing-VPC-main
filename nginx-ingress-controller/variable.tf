# Variables for ConfigMap Management

variable "env" {}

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

variable "node-group-security-group" {
  description = "Node group security group to use as ingress"
  type        = string
}

# Ingress Controller Configuration (LATEST VERSION)
variable "install-nginx-ingress" {
  description = "Whether to install nginx ingress controller"
  type        = bool
  default     = true
}

variable "nginx-ingress-version" {
  description = "Version of nginx ingress controller helm chart"
  type        = string
  default     = "4.13.2"  #  LATEST STABLE VERSION
}

variable "nginx-controller-version" {
  description = "Version of nginx ingress controller image"
  type        = string
  default     = "v1.13.2"  #  LATEST CONTROLLER VERSION
}

variable "ingress-load-balancer-type" {
  description = "Type of AWS load balancer for ingress (nlb or clb)"
  type        = string
  default     = "nlb"

  validation {
    condition     = contains(["nlb", "clb"], var.ingress-load-balancer-type)
    error_message = "Load balancer type must be either 'nlb' (Network Load Balancer) or 'clb' (Classic Load Balancer)."
  }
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
