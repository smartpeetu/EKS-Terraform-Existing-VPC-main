# ConfigMap Configuration Values

env = "dev"
aws-region = "ap-south-1"
cluster-name = "dev-ubi-xops-eks-cluster"
node-group-role-name = "dev-ubi-xops-eks-cluster-nodegroup-role-3079"  # Update with actual role name
node-group-security-group = "sg-0b9ac65ec455cc132"

# Nginx Ingress Controller Configuration (LATEST VERSIONS)
install-nginx-ingress = true
nginx-ingress-version = "4.13.2"        #  Latest Helm chart version
nginx-controller-version = "v1.13.2"    #  Latest controller version
ingress-load-balancer-type = "nlb"      # Network Load Balancer (recommended for AWS)

# Tags
clientname = "UsefulBI"
projectname = "UBI-DevOps-Internal"
employeeemail = "Aakash.Deepu@seufulbi.com"
technologyarea = "DevOps"
projecttechlead = "Aman Gaur"
