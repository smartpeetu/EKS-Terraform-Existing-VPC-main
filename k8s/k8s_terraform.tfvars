# ConfigMap Configuration Values


aws-region = "ap-south-1"
cluster-name = "dev-ubi-xops-eks-cluster"
node-group-role-name = "dev-ubi-xops-eks-cluster-nodegroup-role-3079"  # Update with actual role name

# Additional admin roles
additional-admin-roles = [
  "arn:aws:iam::025066239748:role/AWSReservedSSO_Developer-Tools_cfcd385ad93a3221",
  "arn:aws:iam::025066239748:role/AmazonSSMRoleForInstancesQuickSetup"
]

# Tags
clientname = "UsefulBI"
projectname = "UBI-DevOps-Internal"
employeeemail = "Aakash.Deepu@seufulbi.com"
technologyarea = "DevOps"
projecttechlead = "Aman Gaur"
