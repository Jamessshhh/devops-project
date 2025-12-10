# 🚀 Enterprise DevOps Platform: GitOps & K8s

![Terraform](https://img.shields.io/badge/Infrastructure-Terraform-purple)
![Kubernetes](https://img.shields.io/badge/Orchestration-Kubernetes-blue)
![Docker](https://img.shields.io/badge/Container-Docker-blue)
![ArgoCD](https://img.shields.io/badge/GitOps-ArgoCD-orange)
![CI](https://img.shields.io/badge/CI-GitHub_Actions-black)
![Monitoring](https://img.shields.io/badge/Monitoring-Prometheus_&_Grafana-green)

A complete, production-grade DevOps platform built from scratch. This project demonstrates an end-to-end software delivery pipeline using **Infrastructure as Code (IaC)**, **GitOps**, and **Full-Stack Observability**.

---

## 🏗 Architecture

**Developer** ➔ **GitHub** ➔ **GitHub Actions** (CI) ➔ **DockerHub** ➔ **ArgoCD** (GitOps) ➔ **Kubernetes** ➔ **Prometheus/Grafana**

* **App:** Python Flask Microservice (Multi-stage Docker build).
* **Infrastructure:** Provisioned via **Terraform** (Kind Cluster).
* **CI Pipeline:** Automated testing & containerization via **GitHub Actions**.
* **CD Pipeline:** Zero-touch deployments using **ArgoCD**.
* **Observability:** Real-time monitoring with **Prometheus & Grafana**.

---

## 🛠 Tech Stack

* **Language:** Python 3.9 (Flask)
* **Containerization:** Docker (Multi-stage builds)
* **Orchestration:** Kubernetes (K8s)
* **IaC:** Terraform
* **CI/CD:** GitHub Actions & ArgoCD
* **Monitoring:** Prometheus, Grafana, AlertManager (Helm)

---

## 📸 Screenshots

### 1. GitOps Delivery (ArgoCD)
*(Automated syncing of application state)*
![ArgoCD Dashboard](./path-to-your-argocd-screenshot.png)
### 2. Live Cluster Monitoring (Grafana)
*(Real-time CPU & Memory metrics)*
![Grafana Dashboard](./path-to-your-grafana-screenshot.png)
---

## 🚀 Quick Start

### 1. Prerequisites
* Docker Desktop & Kubernetes enabled
* Terraform & Helm installed

### 2. Infrastructure Setup (Terraform)
```bash
cd terraform
terraform init
terraform apply --auto-approve
# Creates a local K8s cluster named 'devops-cluster'

### 3. Application Deployment (GitOps)
The CI pipeline handles the build. To deploy, install ArgoCD:

```bash
kubectl create namespace argocd
kubectl apply -n argocd -f [https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml](https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml)
Login to ArgoCD: admin / (Get password via kubectl secrets)
Connect Repo: Point ArgoCD to this GitHub repo (k8s/ folder).

###4. Observability Setup (Helm)
```bash
helm repo add prometheus-community [https://prometheus-community.github.io/helm-charts](https://prometheus-community.github.io/helm-charts)
helm install monitoring prometheus-community/kube-prometheus-stack -n monitoring --create-namespace
Access Grafana: Forward port 3000 and login with admin.


