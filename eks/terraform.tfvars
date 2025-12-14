env = "dev"
aws-region = "ap-south-1"

# Existing Default VPC Configuration
existing-vpc-id = "vpc-0d38241b7910def2a"
vpc-cidr-block = "172.31.0.0/16"

# Existing Public Subnets (Default VPC)
existing-public-subnet-ids = ["subnet-0159f5b98bb13acc0", "subnet-065800cb667115781", "subnet-0597e69946478cccf"]  
existing-public-subnet-cidrs = ["172.31.0.0/20", "172.31.16.0/20", "172.31.32.0/20"]

# Private Subnets to be Created
pri-subnet-count = 3
pri-cidr-block = ["172.31.48.0/20", "172.31.64.0/20", "172.31.80.0/20"]
pri-availability-zone = ["ap-south-1a", "ap-south-1b", "ap-south-1c"]
pri-sub-name = "xops-subnet-private"

# NAT Gateway Configuration (to be created)
eip-name = "xops-elasticip-ngw"
ngw-name = "xops-ngw"


# Route Table Configuration
private-rt-name = "xops-private-route-table"
public-rt-name = "xops-public-route-table"

# EKS Configuration
is-eks-cluster-enabled = true
cluster-version = "1.33"
cluster-name = "xops-eks-cluster"
endpoint-private-access = true
endpoint-public-access = true

# EKS Security Group
eks-sg = "xops-eks-sg"

# Additional Admin Roles (Cluster Admin Permissions)
additional-admin-roles = [
  "arn:aws:iam::025066239748:role/AWSReservedSSO_Developer-Tools_cfcd385ad93a3221",
  "arn:aws:iam::025066239748:role/AmazonSSMRoleForInstancesQuickSetup"
]

# On-Demand Node Group Configuration (Single Node Group)
node-group-name = "xops-ondemand-nodes"
instance-types = ["t3a.medium"]  
desired-capacity = 2
min-capacity = 1
max-capacity = 5
disk-size = 50
ami-type = "AL2023_x86_64_STANDARD"

# Launch Template Configuration
launch-template-name = "xops-eks-launch-template"

# EKS Add-ons
addons = [
  { name = "vpc-cni", version = "v1.19.2-eksbuild.1" },
  { name = "coredns", version = "v1.11.4-eksbuild.2" },
  { name = "kube-proxy", version = "v1.31.3-eksbuild.2" },
  { name = "aws-ebs-csi-driver", version = "v1.38.1-eksbuild.1" }
]

# Mandatory Tags for All Resources
clientname = "UsefulBI"
projectname = "UBI-DevOps-Internal"
employeeemail = "Aakash.Deepu@seufulbi.com"
technologyarea = "DevOps"
projecttechlead = "Aman Gaur"
