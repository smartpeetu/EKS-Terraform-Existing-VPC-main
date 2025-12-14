# AWS Auth ConfigMap Management

# Data sources to get EKS cluster information
data "aws_eks_cluster" "cluster" {
  name = var.cluster-name
}

data "aws_iam_role" "node_group_role" {
  name = var.node-group-role-name
}

# ============================================================================
# SAS ESM NAMESPACE FOR ESM APPLICATION
# ============================================================================
resource "kubernetes_namespace_v1" "sas_esm" {
  metadata {
    name = "sas-esm"

    labels = {
      "app.kubernetes.io/name"     = "sas-esm"
      "app.kubernetes.io/instance" = "sas-esm"
    }

    annotations = {
      "managed-by" = "terraform"
    }
  }
}

# ============================================================================
# NGINX INGRESS CONTROLLER INSTALLATION (LATEST VERSION)
# ============================================================================

# Create ingress-nginx namespace
resource "kubernetes_namespace_v1" "ingress_nginx" {
  metadata {
    name = "ingress-nginx"

    labels = {
      "app.kubernetes.io/name"     = "ingress-nginx"
      "app.kubernetes.io/instance" = "ingress-nginx"
    }

    annotations = {
      "managed-by" = "terraform"
    }
  }
}

# Install NGINX Ingress Controller using Helm (LATEST VERSION)
resource "helm_release" "nginx_ingress" {
  name       = "ingress-nginx"
  repository = "https://kubernetes.github.io/ingress-nginx"
  chart      = "ingress-nginx"
  version    = "4.13.2"
  namespace  = kubernetes_namespace_v1.ingress_nginx.metadata[0].name

  # AWS-specific configuration values
  values = [
    yamlencode({
      controller = {
        image = {
          # Latest controller image
          tag = "v1.13.2"
        }

        service = {
          type = "LoadBalancer"
          annotations = {
            "service.beta.kubernetes.io/aws-load-balancer-type"                                = "nlb"
            "service.beta.kubernetes.io/aws-load-balancer-cross-zone-load-balancing-enabled"   = "true"
            "service.beta.kubernetes.io/aws-load-balancer-backend-protocol"                    = "tcp"
            "service.beta.kubernetes.io/aws-load-balancer-connection-idle-timeout"             = "60"
            "service.beta.kubernetes.io/aws-load-balancer-proxy-protocol"                      = "*"
            "service.beta.kubernetes.io/aws-load-balancer-manage-backend-security-group-rules" = "true"
            "service.beta.kubernetes.io/aws-load-balancer-security-groups"                     = var.node-group-security-group
          }
          externalTrafficPolicy = "Local"
        }

        # Resource requests and limits (optimized for latest version)
        resources = {
          requests = {
            cpu    = "100m"
            memory = "90Mi"
          }
          limits = {
            cpu    = "300m"  # Increased for latest version
            memory = "512Mi" # Increased for latest version
          }
        }

        # Node selector for worker nodes
        nodeSelector = {
          "kubernetes.io/os" = "linux"
        }

        # Additional configuration (latest features)
        config = {
          "use-proxy-protocol"         = "true"
          "compute-full-forwarded-for" = "true"
          "use-forwarded-headers"      = "true"
          "enable-brotli"              = "true" # Latest feature
          "ssl-protocols"              = "TLSv1.2 TLSv1.3"
        }

        # Enhanced metrics configuration (latest features)
        metrics = {
          enabled = true
          serviceMonitor = {
            enabled = false # Set to true if you have Prometheus operator
          }
        }

        # Admission webhooks (latest configuration)
        admissionWebhooks = {
          enabled           = true
          failurePolicy     = "Fail"
          port              = 8443
          certificate       = "/usr/local/certificates/cert"
          key               = "/usr/local/certificates/key"
          namespaceSelector = {}
          objectSelector    = {}
        }
      }

      # Default backend (updated for latest version)
      defaultBackend = {
        enabled = true
        image = {
          repository = "registry.k8s.io/defaultbackend-amd64"
          tag        = "1.5"
        }
        resources = {
          requests = {
            cpu    = "10m"
            memory = "20Mi"
          }
          limits = {
            cpu    = "20m"
            memory = "30Mi"
          }
        }
      }
    })
  ]

  # Wait for the deployment to be ready
  wait          = true
  wait_for_jobs = true
  timeout       = 600

  depends_on = [
    kubernetes_namespace_v1.ingress_nginx
  ]

  # Add tags for the resources
  set {
    name  = "controller.service.annotations.service\\.beta\\.kubernetes\\.io/aws-load-balancer-internal"
    value = "true"
  }
}

# ============================================================================
# INGRESS CLASS (Default ingress class for the cluster)
# ============================================================================

# Set nginx as default ingress class
resource "kubernetes_annotations" "nginx_ingress_class_default" {
  api_version = "networking.k8s.io/v1"
  kind        = "IngressClass"

  metadata {
    name = "nginx"
  }

  annotations = {
    "ingressclass.kubernetes.io/is-default-class" = "true"
  }

  depends_on = [helm_release.nginx_ingress]
}

# ============================================================================
# OUTPUTS
# ============================================================================

# Output the load balancer hostname
output "nginx_ingress_load_balancer_hostname" {
  description = "The hostname of the nginx ingress load balancer"
  value = try(
    data.kubernetes_service_v1.nginx_ingress_controller.status[0].load_balancer[0].ingress[0].hostname,
    "Load balancer hostname not yet available"
  )
  depends_on = [helm_release.nginx_ingress]
}

# Data source to get the nginx ingress controller service details
data "kubernetes_service_v1" "nginx_ingress_controller" {
  metadata {
    name      = "ingress-nginx-controller"
    namespace = "ingress-nginx"
  }

  depends_on = [helm_release.nginx_ingress]
}

# Output the ingress class name
output "nginx_ingress_class_name" {
  description = "The name of the nginx ingress class"
  value       = "nginx"
}

# Output the chart and controller versions
output "nginx_ingress_chart_version" {
  description = "Version of the NGINX ingress controller Helm chart"
  value       = "4.13.2"
}

output "nginx_ingress_controller_version" {
  description = "Version of the NGINX ingress controller"
  value       = "v1.13.2"
}