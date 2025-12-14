# NGINX Ingress Controller Installation Guide

## Overview

The updated eks-auth configuration now includes automatic installation of the NGINX Ingress Controller along with the aws-auth ConfigMap setup. This provides a complete ingress solution for your EKS cluster.

## 🎯 What's Added

### 1. **NGINX Ingress Controller via Helm**
- **Chart**: Official kubernetes/ingress-nginx helm chart
- **Version**: 4.8.3 (stable release)
- **Load Balancer**: AWS Network Load Balancer (NLB)
- **Namespace**: ingress-nginx (auto-created)

### 2. **AWS-Optimized Configuration**
- **Proxy Protocol**: Enabled for real client IP preservation
- **Cross-Zone Load Balancing**: Enabled for high availability
- **External Traffic Policy**: Local (better performance)
- **Resource Limits**: Set for production use

### 3. **Default Ingress Class**
- **nginx** set as the default ingress class
- **Automatic selection** for ingress resources without explicit class

## 📁 Updated Files

### **eks-auth/backend.tf** 
```hcl
# Added Helm provider
provider "helm" {
  kubernetes {
    # Uses same EKS cluster authentication
  }
}
```

### **eks-auth/main.tf**
```hcl
# Added NGINX Ingress Controller installation
resource "helm_release" "nginx_ingress" {
  name       = "ingress-nginx"
  repository = "https://kubernetes.github.io/ingress-nginx"
  chart      = "ingress-nginx"
  version    = "4.8.3"
  
  # AWS-specific values for NLB integration
}
```

### **eks-auth/variables.tf**
```hcl
# Added ingress controller configuration options
variable "install-nginx-ingress" { default = true }
variable "nginx-ingress-version" { default = "4.8.3" }
variable "ingress-load-balancer-type" { default = "nlb" }
```

## 🚀 Deployment Steps

### 1. **Update Your Configuration Files**
```bash
# In your eks-auth directory, replace the files:
cp eks_auth_backend_updated.tf backend.tf
cp eks_auth_main_with_ingress.tf main.tf
cp eks_auth_variables_with_ingress.tf variables.tf
cp eks_auth_tfvars_with_ingress.txt terraform.tfvars
```

### 2. **Update Configuration Values**
Edit `eks-auth/terraform.tfvars`:
```hcl
# Update with your actual cluster information
cluster-name = "poc-medium-xops-eks-cluster"
node-group-role-name = "actual-role-name-here"

# Customize ingress if needed
install-nginx-ingress = true
nginx-ingress-version = "4.8.3"
ingress-load-balancer-type = "nlb"
```

### 3. **Initialize with New Providers**
```bash
cd eks-auth/
terraform init -upgrade
```

### 4. **Deploy ConfigMap + Ingress Controller**
```bash
terraform plan -out=tfplan
terraform apply tfplan
```

## 🔍 Verification Steps

### 1. **Check Ingress Controller Deployment**
```bash
# Verify ingress controller pods
kubectl get pods -n ingress-nginx

# Check ingress controller service
kubectl get svc -n ingress-nginx

# Get load balancer hostname
kubectl get svc ingress-nginx-controller -n ingress-nginx -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
```

### 2. **Verify Ingress Class**
```bash
# Check ingress classes
kubectl get ingressclass

# Verify default ingress class
kubectl get ingressclass nginx -o yaml
```

### 3. **Test Load Balancer**
```bash
# Get NLB DNS name
LB_HOSTNAME=$(kubectl get svc ingress-nginx-controller -n ingress-nginx -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
echo "Load Balancer: $LB_HOSTNAME"

# Test connectivity (should return nginx 404 - expected for unconfigured ingress)
curl -I http://$LB_HOSTNAME
```

## 🏗️ AWS Resources Created

### **Network Load Balancer (NLB)**
- **Type**: Application-facing Network Load Balancer
- **Zones**: Cross-zone load balancing enabled
- **Protocol**: TCP (Layer 4)
- **Health Checks**: Kubernetes health check integration

### **Target Groups**
- **HTTP**: Port 80 → NodePort (ingress controller)
- **HTTPS**: Port 443 → NodePort (ingress controller)
- **Health Check**: HTTP path `/healthz`

### **Security Groups**
- **Ingress**: Ports 80, 443 from 0.0.0.0/0
- **Egress**: All traffic (managed by EKS)

## 📊 Key Features

### **Proxy Protocol Support**
- **Real Client IP**: Preserved through NLB → ingress controller
- **X-Forwarded-For**: Properly set for applications
- **X-Real-IP**: Available for backend services

### **SSL Termination**
- **TLS Termination**: At ingress controller level
- **Certificate Management**: Via cert-manager (can be added later)
- **HTTP → HTTPS**: Redirect capability built-in

### **High Availability**
- **Multi-AZ**: Load balancer spans all availability zones
- **Pod Anti-Affinity**: Ingress controller pods distributed
- **Rolling Updates**: Zero-downtime upgrades

## 🎯 Using the Ingress Controller

### **Basic Ingress Resource Example**
```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: example-ingress
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /
spec:
  # No ingressClassName needed (nginx is default)
  rules:
  - host: myapp.example.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: myapp-service
            port:
              number: 80
```

### **HTTPS with TLS**
```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: tls-ingress
spec:
  tls:
  - hosts:
    - myapp.example.com
    secretName: myapp-tls-secret
  rules:
  - host: myapp.example.com
    # ... rest of configuration
```

## 🔧 Customization Options

### **Resource Limits** (Already Configured)
```yaml
controller:
  resources:
    requests:
      cpu: "100m"
      memory: "90Mi"
    limits:
      cpu: "200m"
      memory: "256Mi"
```

### **Autoscaling** (Can be added)
```yaml
controller:
  autoscaling:
    enabled: true
    minReplicas: 2
    maxReplicas: 10
    targetCPUUtilizationPercentage: 80
```

### **Custom Annotations** (Available)
```yaml
controller:
  service:
    annotations:
      service.beta.kubernetes.io/aws-load-balancer-ssl-cert: "arn:aws:acm:region:account:certificate/cert-id"
      service.beta.kubernetes.io/aws-load-balancer-ssl-ports: "https"
```

## 🛠️ Troubleshooting

### **Common Issues**

#### 1. **Ingress Controller Not Ready**
```bash
# Check pod status
kubectl describe pod -n ingress-nginx -l app.kubernetes.io/component=controller

# Check events
kubectl get events -n ingress-nginx --sort-by='.lastTimestamp'
```

#### 2. **Load Balancer Pending**
```bash
# Check service events
kubectl describe svc ingress-nginx-controller -n ingress-nginx

# Verify node security groups allow traffic
aws ec2 describe-security-groups --group-ids sg-xxxxxx
```

#### 3. **502/503 Errors**
```bash
# Check ingress controller logs
kubectl logs -n ingress-nginx -l app.kubernetes.io/component=controller

# Verify backend service endpoints
kubectl get endpoints your-service-name
```

## 💰 Cost Considerations

### **AWS Resources Costs**
- **Network Load Balancer**: ~$16-22/month
- **Data Processing**: $0.006/GB processed
- **Cross-Zone Traffic**: $0.01/GB

### **Optimization Tips**
- **Single NLB**: Serves multiple ingresses
- **Connection Reuse**: HTTP/2 and keep-alive enabled
- **Efficient Routing**: Path-based routing reduces NLB count

This configuration provides a production-ready ingress solution that integrates seamlessly with AWS services and follows EKS best practices for performance, security, and cost optimization.
