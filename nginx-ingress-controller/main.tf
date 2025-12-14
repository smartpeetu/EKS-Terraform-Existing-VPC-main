# ============================================================================
# DATA SOURCES
# ============================================================================
data "aws_eks_cluster" "cluster" {
  name = var.cluster-name
}

data "aws_iam_role" "node_group_role" {
  name = var.node-group-role-name
}

# ============================================================================
# SAS-ESM NAMESPACE FOR ESM APPLICATION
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

  # AWS-specific configuration values for gRPC support
  values = [
    yamlencode({
      controller = {
        image = {
          tag = "v1.13.2"
        }

        # Container ports configuration
        containerPort = {
          http    = 80
          https   = 443
          grpc    = 18082
        }

        # Service configuration with extraPorts for gRPC
        service = {
          type = "LoadBalancer"
          
          # Standard ports
          ports = {
            http  = 80
            https = 443
          }

          # Additional ports for gRPC
          extraPorts = [
            {
              name       = "grpc"
              port       = 18082
              targetPort = 18082
              protocol   = "TCP"
            }
          ]

          # Target ports mapping
          targetPorts = {
            http  = "http"
            https = "https"
            grpc  = "grpc"
          }

          # AWS NLB annotations
          annotations = {
            "service.beta.kubernetes.io/aws-load-balancer-type"                                = "nlb"
            "service.beta.kubernetes.io/aws-load-balancer-cross-zone-load-balancing-enabled"   = "true"
            "service.beta.kubernetes.io/aws-load-balancer-backend-protocol"                    = "tcp"
            "service.beta.kubernetes.io/aws-load-balancer-connection-idle-timeout"             = "3600"  # Increased for gRPC
            "service.beta.kubernetes.io/aws-load-balancer-manage-backend-security-group-rules" = "true"
            "service.beta.kubernetes.io/aws-load-balancer-additional-resource-tags"            = "Environment=${var.env},ProjectName=${var.projectname},ManagedBy=terraform"
          }

          # External traffic policy for session affinity
          externalTrafficPolicy = "Local"
        }

        # Resource requests and limits
        resources = {
          requests = {
            cpu    = "100m"
            memory = "90Mi"
          }
          limits = {
            cpu    = "300m"
            memory = "512Mi"
          }
        }

        # Node selector
        nodeSelector = {
          "kubernetes.io/os" = "linux"
        }

        # NGINX configuration for gRPC support
        config = {
          "use-proxy-protocol"         = "false"
          "compute-full-forwarded-for" = "true"
          "use-forwarded-headers"      = "true"
          "enable-brotli"              = "true"
          "ssl-protocols"              = "TLSv1.2 TLSv1.3"
          "enable-grpc"                = "true"
          "grpc-web"                   = "true"
          "server-snippet"             = <<-EOT
            grpc_read_timeout 3600s;
            grpc_send_timeout 3600s;
            client_body_timeout 3600s;
            client_header_timeout 3600s;
            keepalive_timeout 3600s;
          EOT
        }

        # Metrics configuration
        metrics = {
          enabled = true
          serviceMonitor = {
            enabled = false
          }
        }

        # Admission webhooks configuration
        admissionWebhooks = {
          enabled         = true
          failurePolicy   = "Ignore"
          port            = 8443
          certificate     = "/usr/local/certificates/cert"
          key             = "/usr/local/certificates/key"
          namespaceSelector = {}
          objectSelector    = {}
          
          # Patch job configuration
          patch = {
            enabled = true
            image = {
              repository = "registry.k8s.io/ingress-nginx/kube-webhook-certgen"
              tag        = "v1.4.3"
            }
            # Timeout for webhook operations
            timeoutSeconds = 10
          }
        }

        # Enable additional ports in deployment
        extraArgs = {
          "http-port"  = "80"
          "https-port" = "443"
        }

        # Lifecycle hooks
        lifecycle = {
          preStop = {
            exec = {
              command = [
                "/bin/bash",
                "-c",
                "sleep 5"
              ]
            }
          }
        }
      }

      # Default backend configuration
      defaultBackend = {
        enabled = false
      }

      # TCP services configuration for gRPC
      tcp = {
        "18082" = "sas-esm/sas-enterprise-session-monitor-server:18082"
      }

      # RBAC configuration
      rbac = {
        create = true
        scope  = false
      }

      # Service account configuration  
      serviceAccount = {
        create = true
        name   = "ingress-nginx"
        annotations = {}
      }

      # Pod Security Policy
      podSecurityPolicy = {
        enabled = false
      }
    })
  ]

  # Deployment settings
  wait          = true
  wait_for_jobs = true
  timeout       = 600
  
  depends_on = [
    kubernetes_namespace_v1.ingress_nginx,
    kubernetes_namespace_v1.sas_esm
  ]
}

# ============================================================================
# CONFIGMAP FOR TCP SERVICES (Alternative method)
# ============================================================================
resource "kubernetes_config_map_v1" "tcp_services" {
  metadata {
    name      = "tcp-services"
    namespace = kubernetes_namespace_v1.ingress_nginx.metadata[0].name
    
    labels = {
      "app.kubernetes.io/name"     = "ingress-nginx"
      "app.kubernetes.io/instance" = "ingress-nginx"
    }
  }

  data = {
    "18082" = "sas-esm/sas-enterprise-session-monitor-server:18082"
  }

  depends_on = [helm_release.nginx_ingress]
}

# ============================================================================
# INGRESS CLASS (Default ingress class for the cluster)
# ============================================================================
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
# UPDATE INGRESS CONTROLLER ARGS (FOR TCP SERVICES)
# ============================================================================
resource "null_resource" "update_ingress_args" {

  provisioner "local-exec" {
       command = <<-EOT
         echo "🔧 Updating kubeconfig for EKS cluster..."
         aws eks update-kubeconfig --region ${var.aws-region} --name ${var.cluster-name}
         echo "✅ Kubeconfig updated"
       EOT
     }

  provisioner "local-exec" {
    command = <<-EOT
      # Wait for deployment to be ready
      kubectl wait --for=condition=available --timeout=300s deployment/ingress-nginx-controller -n ${kubernetes_namespace_v1.ingress_nginx.metadata[0].name}
      
      # Update deployment args to include TCP services configmap
      kubectl patch deployment ingress-nginx-controller -n ${kubernetes_namespace_v1.ingress_nginx.metadata[0].name} -p '{
        "spec": {
          "template": {
            "spec": {
              "containers": [
                {
                  "name": "controller",
                  "args": [
                    "/nginx-ingress-controller",
                    "--publish-service=$(POD_NAMESPACE)/ingress-nginx-controller",
                    "--election-id=ingress-nginx-leader",
                    "--controller-class=k8s.io/ingress-nginx",
                    "--ingress-class=nginx",
                    "--configmap=$(POD_NAMESPACE)/ingress-nginx-controller",
                    "--validating-webhook=:8443",
                    "--validating-webhook-certificate=/usr/local/certificates/cert",
                    "--validating-webhook-key=/usr/local/certificates/key",
                    "--tcp-services-configmap=$(POD_NAMESPACE)/tcp-services"
                  ]
                }
              ]
            }
          }
        }
      }'
    EOT
  }

  depends_on = [
    helm_release.nginx_ingress,
    kubernetes_config_map_v1.tcp_services
  ]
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
    namespace = kubernetes_namespace_v1.ingress_nginx.metadata[0].name
  }

  depends_on = [helm_release.nginx_ingress]
}

# Output service ports
output "nginx_ingress_service_ports" {
  description = "All exposed ports on the NLB"
  value = {
    http  = 80
    https = 443  
    grpc  = 18082
  }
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

# Output TCP services configuration
output "tcp_services_configmap" {
  description = "TCP services configuration for gRPC"
  value = {
    "18082" = "sas-esm/sas-enterprise-session-monitor-server:18082"
  }
}
