# ============================================================================
# DATA SOURCES
# ============================================================================

# Data sources to get EKS cluster information
data "aws_eks_cluster" "cluster" {
  name = var.cluster-name
}

data "aws_iam_role" "node_group_role" {
  name = var.node-group-role-name
}

data "aws_caller_identity" "current" {}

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

        # Replica count for HA
        replicaCount = 2

        service = {
          type = "LoadBalancer"
          annotations = {
            "service.beta.kubernetes.io/aws-load-balancer-type"                                = "nlb"
            "service.beta.kubernetes.io/aws-load-balancer-cross-zone-load-balancing-enabled"   = "true"
            "service.beta.kubernetes.io/aws-load-balancer-backend-protocol"                    = "tcp"
            "service.beta.kubernetes.io/aws-load-balancer-connection-idle-timeout"             = "60"
            # "service.beta.kubernetes.io/aws-load-balancer-proxy-protocol"                      = "*"
            "service.beta.kubernetes.io/aws-load-balancer-manage-backend-security-group-rules" = "true"
            "service.beta.kubernetes.io/aws-load-balancer-security-groups"                     = var.node-group-security-group
            "service.beta.kubernetes.io/aws-load-balancer-internal"                            = "true"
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

        # Pod anti-affinity for HA
        affinity = {
          podAntiAffinity = {
            requiredDuringSchedulingIgnoredDuringExecution = [
              {
                labelSelector = {
                  matchExpressions = [
                    {
                      key      = "app.kubernetes.io/name"
                      operator = "In"
                      values   = ["ingress-nginx"]
                    },
                    {
                      key      = "app.kubernetes.io/component"
                      operator = "In"
                      values   = ["controller"]
                    }
                  ]
                }
                topologyKey = "kubernetes.io/hostname"
              }
            ]
          }
        }

        # Additional configuration (latest features)
        config = {
          "use-proxy-protocol"         = "false"
          "compute-full-forwarded-for" = "true"
          "use-forwarded-headers"      = "true"
          "enable-brotli"              = "true" # Latest feature
          "ssl-protocols"              = "TLSv1.2 TLSv1.3"
          "ssl-ciphers"               = "ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384"
          "enable-ocsp"               = "true"
          "hsts"                      = "true"
          "hsts-max-age"              = "31536000"
          "hsts-include-subdomains"   = "true"
          "hsts-preload"              = "true"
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
          # Timeout settings
          timeoutSeconds = 10
          # Additional security
          patch = {
            enabled = true
            image = {
              repository = "registry.k8s.io/ingress-nginx/kube-webhook-certgen"
              tag        = "v1.6.2"
            }
          }
        }

        # Health check configuration
        livenessProbe = {
          httpGet = {
            path   = "/healthz"
            port   = 10254
            scheme = "HTTP"
          }
          initialDelaySeconds = 10
          periodSeconds       = 10
          timeoutSeconds      = 1
          successThreshold    = 1
          failureThreshold    = 5
        }

        readinessProbe = {
          httpGet = {
            path   = "/healthz"
            port   = 10254
            scheme = "HTTP"
          }
          initialDelaySeconds = 10
          periodSeconds       = 10
          timeoutSeconds      = 1
          successThreshold    = 1
          failureThreshold    = 3
        }
      }

      # Default backend (updated for latest version)
      defaultBackend = {
        enabled = false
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

      # RBAC configuration
      rbac = {
        create = true
        scope  = false
      }

      # Pod Security Policy (if needed)
      podSecurityPolicy = {
        enabled = false
      }

      # Service Account configuration
      serviceAccount = {
        create = true
        name   = ""
        annotations = {}
      }
    })
  ]

  # Wait for the deployment to be ready
  wait          = true
  wait_for_jobs = true
  timeout       = 600

  depends_on = [
    kubernetes_namespace_v1.ingress_nginx,
  ]

  # Add tags for the resources
  set {
    name  = "controller.service.annotations.service\\.beta\\.kubernetes\\.io/aws-load-balancer-internal"
    value = "true"
  }
}  

# ============================================================================
# NETWORK POLICY (Optional - for enhanced security)
# ============================================================================
resource "kubernetes_network_policy_v1" "nginx_ingress_netpol" {
  metadata {
    name      = "nginx-ingress-netpol"
    namespace = kubernetes_namespace_v1.ingress_nginx.metadata[0].name
  }

  spec {
    pod_selector {
      match_labels = {
        "app.kubernetes.io/name" = "ingress-nginx"
      }
    }

    policy_types = ["Ingress", "Egress"]

    ingress {
      from {
        namespace_selector {}
      }

      ports {
        protocol = "TCP"
        port     = "80"
      }

      ports {
        protocol = "TCP"
        port     = "443"
      }

      ports {
        protocol = "TCP"
        port     = "8443"
      }
    }

    egress {
      # Allow all egress traffic
    }
  }

  depends_on = [helm_release.nginx_ingress]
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
# HORIZONTAL POD AUTOSCALER (Optional)
# ============================================================================
resource "kubernetes_horizontal_pod_autoscaler_v2" "nginx_ingress_hpa" {
  metadata {
    name      = "nginx-ingress-controller-hpa"
    namespace = kubernetes_namespace_v1.ingress_nginx.metadata[0].name
  }

  spec {
    scale_target_ref {
      api_version = "apps/v1"
      kind        = "Deployment"
      name        = "ingress-nginx-controller"
    }

    min_replicas = 2
    max_replicas = 10

    metric {
      type = "Resource"
      resource {
        name = "cpu"
        target {
          type                = "Utilization"
          average_utilization = 70
        }
      }
    }

    metric {
      type = "Resource"
      resource {
        name = "memory"
        target {
          type                = "Utilization"
          average_utilization = 80
        }
      }
    }
  }

  depends_on = [helm_release.nginx_ingress]
}


# ============================================================================
# ADDITIONAL VARIABLES
# ============================================================================

variable "enable_network_policy" {
  description = "Enable network policies for enhanced security"
  type        = bool
  default     = true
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

output "nginx_ingress_namespace" {
  description = "The namespace where NGINX Ingress Controller is deployed"
  value       = kubernetes_namespace_v1.ingress_nginx.metadata[0].name
}


