# EKS Infrastructure with NGINX Ingress Controller

A production-ready Amazon EKS cluster infrastructure using Terraform with automated CI/CD pipelines, comprehensive tagging, and NGINX ingress controller.

## 🏗️ Architecture Overview

This repository implements a **two-stage deployment approach** to eliminate Terraform circular dependencies while providing a complete EKS solution:

- **Stage 1 (eks/)**: EKS cluster, VPC networking, IAM roles, and node groups
- **Stage 2 (eks-auth/)**: Kubernetes ConfigMap for admin access and NGINX ingress controller

### Key Features

- ✅ **Hybrid VPC Approach**: Uses existing default VPC with new private subnets
- ✅ **Single On-Demand Node Group**: With comprehensive tagging via launch templates
- ✅ **Admin Role Management**: Additional IAM roles with cluster admin permissions
- ✅ **NGINX Ingress Controller**: Production-ready with AWS NLB integration
- ✅ **CI/CD Ready**: GitHub Actions workflows for automated deployment
- ✅ **Security Best Practices**: Private subnets, encrypted storage, proper RBAC

## 📁 Repository Structure

```
eks-terraform/
├── .github/workflows/
│   ├── terraform.yaml              # CI/CD pipeline for Terraform
│   └── k8s-deployment.yaml         # Kubernetes application deployment
│
├── eks/                            # Stage 1: EKS Cluster Infrastructure
│   ├── terraform.tfvars            # Configuration values
│   ├── main.tf                     # Module call with parameters
│   ├── variables.tf                # Root variables
│   ├── backend.tf                  # Terraform backend configuration
|── module/
│   ├── vpc.tf                  # Hybrid VPC + private subnet creation
│   ├── eks.tf                  # EKS cluster and node groups
│   ├── iam.tf                  # IAM roles and policies
│   ├── gather.tf               # Data sources
│   └── variables.tf            # Module variables
│
├── k8s/                       # Stage 2: Kubernetes Configuration
│   ├── terraform.tfvars            # ConfigMap and ingress settings
│   ├── main.tf                     # AWS auth ConfigMap + NGINX ingress
│   ├── variables.tf                # Configuration variables
│   └── backend.tf                  # Backend with Kubernetes and Helm providers
│
└── README.md                       # This file
```

## 🚀 Quick Start

### Prerequisites

- **AWS CLI** configured with appropriate permissions
- **Terraform** >= 1.10.3
- **kubectl** for cluster interaction
- **Helm** (optional, for manual chart management)

### Required AWS Permissions

Your AWS credentials need permissions for:
- EKS cluster management
- VPC and networking resources
- IAM role and policy management
- EC2 instances and launch templates
- Load balancers and target groups

## 🔧 Configuration

### 1. Update VPC Configuration

Edit `eks/terraform.tfvars` with your actual AWS environment:

```hcl
# Default VPC Configuration
existing-vpc-id = "vpc-12345abcdef"  # Your default VPC ID
existing-public-subnet-ids = [
  "subnet-12345abc",  # Replace with your public subnet IDs
  "subnet-67890def",
  "subnet-abcde123"
]

# Private subnet CIDR blocks (will be created)
pri-cidr-block = ["172.31.48.0/20", "172.31.64.0/20", "172.31.80.0/20"]
pri-availability-zone = ["ap-south-1a", "ap-south-1b", "ap-south-1c"]

# Additional admin roles
additional-admin-roles = [
  "arn:aws:iam::ACCOUNT:role/YourAdminRole1",
  "arn:aws:iam::ACCOUNT:role/YourAdminRole2"
]
```

### 2. Update Organizational Tags

Update the mandatory tags in both `eks/terraform.tfvars` and `eks-auth/terraform.tfvars`:

```hcl
clientname = "Your-Organization"
projectname = "Your-Project-Name"
employeeemail = "your-email@company.com"
technologyarea = "DevOps"
projecttechlead = "Your Name"
```

## 🚀 Deployment Instructions

### Stage 1: Deploy EKS Cluster

```bash
# Navigate to EKS directory
cd eks/

# Initialize Terraform
terraform init

# Review the deployment plan
terraform plan -out=tfplan

# Deploy the EKS cluster
terraform apply tfplan

# Get cluster information for Stage 2
terraform output cluster_name
terraform output node_group_role_arn

# Configure kubectl
aws eks update-kubeconfig --region ap-south-1 --name $(terraform output -raw cluster_name)

# Verify cluster is ready
kubectl get nodes
```

### Stage 2: Configure Admin Access and Ingress

```bash
# Navigate to auth directory
cd ../eks-auth/

# Update terraform.tfvars with actual cluster information
# cluster-name = "output from Stage 1"
# node-group-role-name = "actual role name from AWS console"

# Initialize with Kubernetes and Helm providers
terraform init

# Deploy ConfigMap and NGINX ingress controller
terraform plan -out=tfplan
terraform apply tfplan

# Verify ingress controller deployment
kubectl get pods -n ingress-nginx
kubectl get svc -n ingress-nginx

# Get load balancer hostname
kubectl get svc ingress-nginx-controller -n ingress-nginx -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
```

## 🔍 Verification

### EKS Cluster Health

```bash
# Check cluster status
aws eks describe-cluster --name your-cluster-name --query 'cluster.status'

# Verify nodes are ready
kubectl get nodes -o wide

# Check node group status
aws eks describe-nodegroup --cluster-name your-cluster-name --nodegroup-name your-nodegroup-name

# Verify all pods are running
kubectl get pods --all-namespaces
```

### Admin Access Verification

```bash
# Check aws-auth ConfigMap
kubectl get configmap aws-auth -n kube-system -o yaml

# Test admin permissions (after assuming admin role)
kubectl auth can-i "*" "*" --all-namespaces

# List all resources to verify access
kubectl get all --all-namespaces
```

### Ingress Controller Verification

```bash
# Check ingress controller pods
kubectl get pods -n ingress-nginx

# Verify service and load balancer
kubectl get svc -n ingress-nginx

# Test load balancer connectivity
LB_HOSTNAME=$(kubectl get svc ingress-nginx-controller -n ingress-nginx -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
curl -I http://$LB_HOSTNAME  # Should return nginx 404 (normal for unconfigured ingress)

# Check ingress class
kubectl get ingressclass
```

## 🛠️ CI/CD Pipeline

The repository includes GitHub Actions workflows for automated deployment:

### Terraform Pipeline (`.github/workflows/terraform.yaml`)

- **Triggers**: Pull requests and main branch pushes
- **Stages**: Plan, Apply, Destroy (manual)
- **Security**: Uses OIDC for AWS authentication
- **Environments**: Supports multiple environments (dev, staging, prod)

### Kubernetes Deployment Pipeline (`.github/workflows/k8s-deployment.yaml`)

- **Triggers**: Application code changes
- **Actions**: Build, test, and deploy applications to EKS
- **Integration**: Works with the ingress controller for routing

### Required GitHub Secrets

```bash
# AWS Configuration
AWS_REGION                 # ap-south-1
AWS_ACCOUNT_ID            # Your AWS account ID

# Terraform Backend
TF_VAR_bucket_name        # S3 bucket for Terraform state
TF_VAR_bucket_region      # S3 bucket region

# EKS Configuration
TF_VAR_cluster_name       # EKS cluster name
TF_VAR_additional_admin_roles  # JSON array of admin role ARNs
```

## 📋 Infrastructure Details

### Network Architecture

```
Default VPC (172.31.0.0/16)
├── Existing Public Subnets (172.31.0.0/20, 172.31.16.0/20, 172.31.32.0/20)
│   ├── Internet Gateway (existing)
│   ├── NAT Gateway (created)
│   └── Public Route Table (existing + associations)
└── New Private Subnets (172.31.48.0/20, 172.31.64.0/20, 172.31.80.0/20)
    ├── EKS Node Groups
    ├── Private Route Table → NAT Gateway
    └── EKS Control Plane Endpoints
```

### EKS Configuration

- **Version**: 1.32
- **Networking**: Private subnets only
- **Endpoint Access**: Private (configurable to public for setup)
- **Node Groups**: Single on-demand group with launch template
- **Instance Types**: t3a.medium, t3.medium (multi-type for availability)
- **Storage**: Encrypted GP3 volumes (50GB)

### NGINX Ingress Controller

- **Chart Version**: 4.8.3
- **Load Balancer**: AWS Network Load Balancer (NLB)
- **Features**: Proxy protocol, SSL termination, health checks
- **Namespace**: ingress-nginx
- **Default Class**: nginx

## 🎯 Usage Examples

### Deploy an Application with Ingress

```yaml
# example-app.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: example-app
spec:
  replicas: 3
  selector:
    matchLabels:
      app: example-app
  template:
    metadata:
      labels:
        app: example-app
    spec:
      containers:
      - name: app
        image: nginx:alpine
        ports:
        - containerPort: 80
---
apiVersion: v1
kind: Service
metadata:
  name: example-app-service
spec:
  selector:
    app: example-app
  ports:
  - port: 80
    targetPort: 80
---
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: example-app-ingress
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /
spec:
  # Uses default nginx ingress class
  rules:
  - host: myapp.example.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: example-app-service
            port:
              number: 80
```

### SSL/TLS Configuration

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: tls-example
  annotations:
    cert-manager.io/cluster-issuer: "letsencrypt-prod"  # If using cert-manager
spec:
  tls:
  - hosts:
    - myapp.example.com
    secretName: myapp-tls
  rules:
  - host: myapp.example.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: example-app-service
            port:
              number: 80
```

## 🔧 Maintenance

### Updating the Cluster

```bash
# Update EKS version
cd eks/
# Edit terraform.tfvars: cluster-version = "1.33"
terraform plan -target=module.eks.aws_eks_cluster.eks
terraform apply -target=module.eks.aws_eks_cluster.eks

# Update node groups (will trigger rolling update)
terraform plan -target=module.eks.aws_eks_node_group.ondemand-node
terraform apply -target=module.eks.aws_eks_node_group.ondemand-node
```

### Adding Admin Roles

```bash
# Edit eks-auth/terraform.tfvars
# Add new role ARN to additional-admin-roles list
cd eks-auth/
terraform plan
terraform apply
```

### Updating NGINX Ingress Controller

```bash
cd eks-auth/
# Edit terraform.tfvars: nginx-ingress-version = "4.9.0"
terraform plan -target=helm_release.nginx_ingress
terraform apply -target=helm_release.nginx_ingress
```

## 🚨 Troubleshooting

### Common Issues

#### EKS Endpoint Connectivity
```bash
# If getting timeout errors, temporarily enable public access
# In eks/terraform.tfvars:
endpoint-public-access = true

# Apply change
terraform apply -target=module.eks.aws_eks_cluster.eks

# After configuration, disable public access
endpoint-public-access = false
terraform apply -target=module.eks.aws_eks_cluster.eks
```

#### Node Group Issues
```bash
# Check node group events
aws eks describe-nodegroup --cluster-name CLUSTER_NAME --nodegroup-name NODE_GROUP_NAME

# Verify launch template
aws ec2 describe-launch-templates --launch-template-names TEMPLATE_NAME

# Check node status
kubectl describe nodes
```

#### Ingress Controller Issues
```bash
# Check controller pods
kubectl logs -n ingress-nginx -l app.kubernetes.io/component=controller

# Verify load balancer
kubectl describe svc ingress-nginx-controller -n ingress-nginx

# Check ingress resources
kubectl get ingress --all-namespaces
```

### Getting Help

- **AWS EKS Logs**: Enable control plane logging in EKS console
- **CloudTrail**: Review API calls for permission issues
- **VPC Flow Logs**: Debug network connectivity issues
- **CloudWatch**: Monitor cluster and application metrics

## 💰 Cost Estimation

### Monthly AWS Costs (ap-south-1 region)

- **EKS Control Plane**: ~$72/month
- **EC2 Instances**: 2x t3a.medium ~$60/month
- **Network Load Balancer**: ~$16-22/month
- **NAT Gateway**: ~$45/month + data processing
- **EBS Storage**: 2x 50GB GP3 ~$8/month
- **Data Transfer**: Variable based on usage

**Total Estimated**: ~$201-207/month (excluding data transfer)

### Cost Optimization Tips

- Use Spot instances for non-critical workloads
- Enable cluster autoscaler for dynamic scaling
- Implement proper resource requests/limits
- Use single NLB for multiple applications
- Monitor and optimize data transfer costs

## 🔐 Security Considerations

### Network Security
- EKS nodes in private subnets only
- Security groups with minimal required access
- NACLs for additional layer of protection
- Private endpoint access for production

### IAM Security
- Least privilege access for node groups
- Separate IAM roles for different functions
- Regular audit of admin access roles
- Use AWS IAM Access Analyzer

### Kubernetes Security
- RBAC configured via aws-auth ConfigMap
- Network policies for pod-to-pod communication
- Pod Security Standards enforcement
- Regular security scanning of container images

## 📚 Additional Resources

- [AWS EKS Best Practices](https://aws.github.io/aws-eks-best-practices/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [NGINX Ingress Controller](https://kubernetes.github.io/ingress-nginx/)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)


---

**Note**: Replace placeholder values (account IDs, role ARNs, VPC IDs, etc.) with your actual AWS resource identifiers before deployment.
