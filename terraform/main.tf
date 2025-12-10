terraform {
  required_providers {
    kind = {
      source = "tehcyx/kind"
      version = "0.2.1"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.0.0"
    }
  }
}

provider "kind" {}

# This resource tells Terraform to create a Cluster
resource "kind_cluster" "default" {
  name = "devops-cluster"
  wait_for_ready = true
  
  kind_config {
    kind = "Cluster"
    api_version = "kind.x-k8s.io/v1alpha4"
    
    # One Manager (Control Plane)
    node {
      role = "control-plane"
    }
    # One Worker (Where your app will live)
    node {
      role = "worker"
    }
  }
}

# Print the cluster info when done
output "cluster_endpoint" {
  value = kind_cluster.default.endpoint
}