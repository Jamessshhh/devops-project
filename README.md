<div align="center">

# DevOps Platform: IaC, CI/CD and GitOps on Kubernetes

### A hands-on, end-to-end delivery pipeline: Terraform → kind → GitHub Actions → Docker Hub → Argo CD → Kubernetes

[![Terraform](https://img.shields.io/badge/IaC-Terraform-7B42BC?logo=terraform&logoColor=white)](https://www.terraform.io/)
[![Kubernetes](https://img.shields.io/badge/Orchestration-Kubernetes-326CE5?logo=kubernetes&logoColor=white)](https://kubernetes.io/)
[![Docker](https://img.shields.io/badge/Container-Docker-2496ED?logo=docker&logoColor=white)](https://www.docker.com/)
[![GitHub Actions](https://img.shields.io/badge/CI-GitHub%20Actions-2088FF?logo=githubactions&logoColor=white)](https://github.com/features/actions)
[![Argo CD](https://img.shields.io/badge/GitOps-Argo%20CD-EF7B4D?logo=argo&logoColor=white)](https://argo-cd.readthedocs.io/)
[![Prometheus & Grafana](https://img.shields.io/badge/Monitoring-Prometheus%20%26%20Grafana-E6522C?logo=prometheus&logoColor=white)](https://prometheus.io/)
[![Python](https://img.shields.io/badge/Python-Flask-3776AB?logo=python&logoColor=white)](https://flask.palletsprojects.com/)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

[**Architecture**](#architecture) ·
[**Quick start**](#quick-start) ·
[**CI/CD**](#cicd-pipeline) ·
[**Terraform**](#infrastructure-terraform) ·
[**Limitations**](#limitations-and-honest-notes) ·
[**Roadmap**](#roadmap)

</div>

---

## Overview

This project demonstrates the **full software-delivery loop** on a local machine: infrastructure is declared in code, every push builds and publishes a container image, and the cluster is kept in sync with Git.

A tiny Flask service is the payload. The point of the repo is everything *around* it:

| Stage | What happens | Tooling |
|---|---|---|
| **Provision** | A two-node Kubernetes cluster is created from code | Terraform + `kind` |
| **Build** | Every push that touches `app/` builds a Docker image and publishes it with two tags | GitHub Actions + Docker Hub |
| **Deploy** | Kubernetes manifests in `k8s/` run the app as two replicas behind a Service; Argo CD can keep the cluster in sync with Git | Kubernetes + Argo CD |
| **Observe** | Cluster-level metrics and dashboards | Prometheus + Grafana (Helm) |

> [!NOTE]
> This is a learning and portfolio project, not a production platform. The [Limitations](#limitations-and-honest-notes) section is explicit about what is automated, what is set up by hand, and what is still missing.

---

## Contents

- [Architecture](#architecture)
- [What's in the repo vs. set up by hand](#whats-in-the-repo-vs-set-up-by-hand)
- [Tech stack](#tech-stack)
- [Quick start](#quick-start)
- [The application](#the-application)
- [CI/CD pipeline](#cicd-pipeline)
- [Infrastructure (Terraform)](#infrastructure-terraform)
- [Kubernetes manifests](#kubernetes-manifests)
- [Things to try](#things-to-try)
- [Project structure](#project-structure)
- [Troubleshooting](#troubleshooting)
- [Limitations and honest notes](#limitations-and-honest-notes)
- [Roadmap](#roadmap)
- [Author](#author)
- [License](#license)

---

## Architecture

```mermaid
flowchart LR
    DEV["Developer"] -->|git push| GH["GitHub<br/>main branch"]
    GH -->|"changes under app/"| CI["GitHub Actions<br/>build + push image"]
    CI -->|"tags: latest + commit SHA"| DH[("Docker Hub<br/>devops-project image")]
    GH -.->|"Argo CD watches k8s/"| ARGO["Argo CD<br/>installed manually"]

    subgraph K8S["kind cluster · provisioned by Terraform"]
        direction TB
        ARGO
        SVC["Service: python-service<br/>LoadBalancer · port 80"] --> POD["Deployment: python-app<br/>2 replicas · port 5001"]
        MON["Prometheus + Grafana<br/>Helm · optional"]
    end

    ARGO -->|apply manifests| POD
    DH -->|image pull| POD
    MON -.->|scrapes cluster metrics| POD
```

**In words:** Terraform creates the cluster. Pushing code to `main` triggers GitHub Actions, which builds the image and publishes it to Docker Hub. The Deployment pulls that image; Argo CD (once installed) watches the `k8s/` folder in this repo and applies any manifest changes to the cluster. Prometheus and Grafana can be added with one Helm command for cluster observability.

---

## What's in the repo vs. set up by hand

Being clear about this matters, because some pieces are code in this repo and others are commands you run once.

| Piece | Status | Where |
|---|---|---|
| Flask application | In the repo | `app/app.py` |
| Dockerfile | In the repo | `app/Dockerfile` |
| Kubernetes Deployment + Service | In the repo | `k8s/` |
| Terraform cluster definition | In the repo | `terraform/main.tf` |
| CI workflow (build + push) | In the repo | `.github/workflows/ci.yml` |
| **Argo CD** | **Installed by hand** (steps below) and pointed at `k8s/` through the UI or an `Application` manifest | Quick start, step 4 |
| **Prometheus + Grafana** | **Installed by hand** with Helm (steps below) | Quick start, step 6 |
| GitHub repository secrets | Configured by hand | Repo → Settings → Secrets |

---

## Tech stack

| Area | Technology |
|---|---|
| Application | Python 3.9, Flask 3.0.0 |
| Containers | Docker (`python:3.9-slim` base image) |
| Orchestration | Kubernetes, run locally with [`kind`](https://kind.sigs.k8s.io/) |
| Infrastructure as code | Terraform with the `tehcyx/kind` provider (v0.2.1) |
| CI | GitHub Actions (`checkout@v4`, `login-action@v3`, `build-push-action@v5`) |
| Registry | Docker Hub |
| GitOps / CD | Argo CD |
| Monitoring | `kube-prometheus-stack` via Helm (Prometheus, Grafana, Alertmanager) |

---

## Quick start

### Prerequisites

| Tool | Notes |
|---|---|
| [Docker Desktop](https://www.docker.com/products/docker-desktop/) | Must be **running**; `kind` nodes are Docker containers |
| [Terraform](https://developer.hashicorp.com/terraform/install) | 1.5+ (developed with 1.5.7) |
| [`kubectl`](https://kubernetes.io/docs/tasks/tools/) | Talks to the cluster |
| [Helm](https://helm.sh/docs/intro/install/) | Only for the monitoring step |
| Docker Hub account | Only if you want CI to publish your own image |

### 1. Provision the cluster

```bash
git clone https://github.com/Jamessshhh/devops-project.git
cd devops-project/terraform

terraform init
terraform apply            # add --auto-approve to skip the confirmation prompt
```

This creates a `kind` cluster named **`devops-cluster`** with one control-plane node and one worker. Terraform also writes a kubeconfig file next to `main.tf`; point `kubectl` at it and check the nodes:

```bash
export KUBECONFIG="$PWD/devops-cluster-config"
kubectl get nodes          # expect two nodes in Ready state
```

### 2. Configure CI (one-time)

In your GitHub repo go to **Settings → Secrets and variables → Actions** and add:

| Secret | Value |
|---|---|
| `DOCKER_USERNAME` | Your Docker Hub username |
| `DOCKER_PASSWORD` | A Docker Hub [access token](https://docs.docker.com/security/for-developers/access-tokens/) (preferred over your password) |

Then edit `k8s/deployment.yaml` so the `image:` line points to **your** Docker Hub repository (`<your-username>/devops-project`). The manifest currently references the author's image.

Push any change under `app/` to `main` and watch the **Actions** tab build and publish the image.

### 3. Deploy the app

The simplest way, straight from the manifests:

```bash
kubectl apply -f k8s/
kubectl get pods -w        # wait for both python-app pods to be Running
```

Prefer GitOps? Skip this step and use Argo CD in the next one.

### 4. Optional: GitOps with Argo CD

Install Argo CD:

```bash
kubectl create namespace argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl get pods -n argocd -w
```

Open the UI and log in as `admin`:

```bash
# Initial admin password
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d; echo

# Expose the UI at https://localhost:8080
kubectl port-forward svc/argocd-server -n argocd 8080:443
```

Connect this repo by pointing an Argo CD application at the `k8s/` folder. You can click through the UI, or apply a declarative `Application` (saved e.g. as `argocd/application.yaml`):

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: python-app
  namespace: argocd
spec:
  project: default
  source:
    repoURL: https://github.com/Jamessshhh/devops-project.git
    targetRevision: main
    path: k8s
  destination:
    server: https://kubernetes.default.svc
    namespace: default
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
```

### 5. Reach the app

On `kind` the Service type `LoadBalancer` never receives an external IP (it stays `<pending>`), so use a port-forward:

```bash
kubectl port-forward svc/python-service 8080:80
curl http://localhost:8080
```

```json
{
  "message": "Hello from the DevOps Project!",
  "hostname": "python-app-7c9d8b6f5-abcde",
  "server_time": "2025-12-10 07:34:00"
}
```

### 6. Optional: observability with Prometheus and Grafana

```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
helm install monitoring prometheus-community/kube-prometheus-stack \
  -n monitoring --create-namespace
```

Open Grafana:

```bash
kubectl port-forward svc/monitoring-grafana 3000:80 -n monitoring
# username: admin
kubectl get secret monitoring-grafana -n monitoring \
  -o jsonpath="{.data.admin-password}" | base64 -d; echo
```

Then browse to **http://localhost:3000**. The pre-built dashboards show node, pod and namespace metrics. The app itself does not expose a `/metrics` endpoint yet (see [Roadmap](#roadmap)), so these are cluster-level views.

### 7. Tear down

```bash
cd terraform
terraform destroy
```

---

## The application

A deliberately small Flask service, so the focus stays on the delivery pipeline.

| Endpoint | Method | Response |
|---|---|---|
| `/` | `GET` | JSON with a greeting, the serving **pod's hostname**, and the server time |

Returning the hostname makes load balancing visible: each replica reports a different pod name.

**Run it locally**

```bash
# with Docker
docker build -t devops-project ./app
docker run --rm -p 5001:5001 devops-project
curl http://localhost:5001

# or directly with Python
pip install -r app/requirements.txt
python app/app.py
```

The app listens on **port 5001** on all interfaces.

---

## CI/CD pipeline

**Workflow:** `.github/workflows/ci.yml` ("CI Pipeline")

```mermaid
flowchart LR
    A["Push to main<br/>touching app/**"] --> B["Checkout code"]
    B --> C["Log in to Docker Hub<br/>using repo secrets"]
    C --> D["Build image from ./app"]
    D --> E["Push two tags"]
    E --> F[("latest<br/>commit SHA")]
```

| Detail | Value |
|---|---|
| Trigger | Push to `main` that changes files under `app/` |
| Runner | `ubuntu-latest` |
| Build context | `./app` |
| Image tags | `<DOCKER_USERNAME>/devops-project:latest` and `<DOCKER_USERNAME>/devops-project:<commit-sha>` |
| Required secrets | `DOCKER_USERNAME`, `DOCKER_PASSWORD` |

The path filter means documentation, Terraform and manifest changes do not rebuild the image.

> [!IMPORTANT]
> **How a new image reaches the cluster.** The Deployment references the `latest` tag. Argo CD detects changes to the *manifests in Git*, and `latest` never changes in Git, so a new image alone does not trigger a sync. After CI publishes a new image, roll the pods to pull it (`imagePullPolicy: Always` is already set):
>
> ```bash
> kubectl rollout restart deployment/python-app
> ```
>
> A fully hands-off flow would deploy the immutable **commit-SHA tag** and have CI (or Argo CD Image Updater) write that tag into the manifest. That is on the [Roadmap](#roadmap).

---

## Infrastructure (Terraform)

Defined in `terraform/main.tf`.

| Setting | Value |
|---|---|
| Provider | `tehcyx/kind` **0.2.1** (pinned) |
| Cluster name | `devops-cluster` |
| Nodes | 1 control-plane + 1 worker |
| Readiness | `wait_for_ready = true`, so `apply` returns when the cluster is usable |
| Output | `cluster_endpoint` |
| Lock file | `.terraform.lock.hcl` is committed for reproducible provider versions |

The `hashicorp/kubernetes` provider is declared (`>= 2.0.0`) but not used by any resource yet.

**Generated files stay local.** `terraform apply` creates `terraform.tfstate` and a kubeconfig (`devops-cluster-config`). Both contain cluster credentials and are excluded by `.gitignore`. Never commit them.

---

## Kubernetes manifests

| File | Resource | Highlights |
|---|---|---|
| `k8s/deployment.yaml` | `Deployment/python-app` | 2 replicas, container port 5001, `imagePullPolicy: Always` |
| `k8s/service.yaml` | `Service/python-service` | Type `LoadBalancer`, port 80 → container port 5001, selects `app: python-app` |

Two replicas give basic availability: if one pod dies the other keeps serving while Kubernetes replaces it.

---

## Things to try

**See load balancing.** A port-forward pins to one pod, so test from inside the cluster instead. You should see both pod hostnames:

```bash
kubectl run curl --rm -it --restart=Never --image=curlimages/curl -- \
  sh -c 'for i in 1 2 3 4 5 6; do curl -s python-service; echo; done'
```

**Watch self-healing.** Delete a pod and watch Kubernetes replace it:

```bash
kubectl delete pod -l app=python-app --wait=false
kubectl get pods -w
```

**Feel GitOps (with `selfHeal: true`).** Scale by hand and watch Argo CD revert it to the Git state:

```bash
kubectl scale deployment/python-app --replicas=5
kubectl get pods -w        # drifts back to 2
```

To scale for real, change `replicas` in `k8s/deployment.yaml` and push.

---

## Project structure

```text
.
├── app/
│   ├── app.py                  # Flask service (GET / → JSON)
│   ├── Dockerfile              # python:3.9-slim image, listens on 5001
│   └── requirements.txt        # flask==3.0.0
├── k8s/
│   ├── deployment.yaml         # python-app · 2 replicas
│   └── service.yaml            # python-service · LoadBalancer :80 → :5001
├── terraform/
│   ├── main.tf                 # kind cluster: 1 control-plane + 1 worker
│   └── .terraform.lock.hcl     # pinned provider hashes
├── .github/
│   └── workflows/
│       └── ci.yml              # build and push image to Docker Hub
├── .gitignore
└── README.md
```

---

## Troubleshooting

| Symptom | What to try |
|---|---|
| `terraform apply` fails or hangs | Make sure Docker Desktop is running (`docker ps`), then re-run |
| `kubectl` talks to the wrong cluster | `export KUBECONFIG="$PWD/terraform/devops-cluster-config"` and check `kubectl config current-context` shows `kind-devops-cluster` |
| Service `EXTERNAL-IP` is `<pending>` | Expected on `kind`. Use `kubectl port-forward svc/python-service 8080:80` |
| `ImagePullBackOff` | Confirm the CI run succeeded, the `image:` in `k8s/deployment.yaml` matches your Docker Hub repo, and the repo is public (or add an image-pull secret) |
| `exec format error` or "no match for platform" | CPU-architecture mismatch, e.g. an `amd64`-only image on an Apple Silicon (`arm64`) cluster. Build a multi-platform image (see [Roadmap](#roadmap)) |
| Pushed new code but the app did not change | The tag is `latest`; run `kubectl rollout restart deployment/python-app` |
| Argo CD shows `OutOfSync` or cannot reach the repo | Check `repoURL`, `targetRevision: main` and `path: k8s` in the application |
| Can't log in to Argo CD | Re-run the `argocd-initial-admin-secret` command; the username is `admin` |
| Port already in use | Pick another local port, e.g. `8081:80` |

---

## Limitations and honest notes

- **Not production-grade.** It is a compact demonstration of the delivery loop, not a hardened platform.
- **CI builds and pushes only.** There are no automated tests, linting, or image scanning in the pipeline yet.
- **Deployment trigger.** With the mutable `latest` tag, a new image does not by itself cause an Argo CD sync (see [CI/CD pipeline](#cicd-pipeline)).
- **Argo CD and Prometheus/Grafana are manual installs**, not provisioned by Terraform.
- **Application hardening is minimal.** The Docker image is single-stage and runs as root, the app uses Flask's built-in development server rather than a production WSGI server, and there are no readiness/liveness probes or resource requests/limits.
- **Python 3.9** has reached end of life; a current Python base image is recommended.
- **No application metrics.** Monitoring shows cluster and pod health, not request-level metrics.
- **Local only.** Everything runs on a single-machine `kind` cluster; nothing has been tested on a managed cloud cluster.

---

## Roadmap

- [ ] Commit a declarative Argo CD `Application` manifest (`argocd/application.yaml`)
- [ ] Deploy immutable image tags: CI updates the manifest with the commit SHA, or use Argo CD Image Updater
- [ ] Add a test and lint stage (`pytest`, `ruff`) before the build, plus image scanning (e.g. Trivy)
- [ ] Multi-stage Docker build, non-root user, current Python version, and a production server (e.g. Gunicorn)
- [ ] Multi-architecture images (`linux/amd64` + `linux/arm64`) via QEMU and Buildx
- [ ] Health endpoints with readiness/liveness probes, plus resource requests and limits
- [ ] `/metrics` endpoint, a `ServiceMonitor`, and a Grafana dashboard for the app
- [ ] Provision Argo CD and the monitoring stack from Terraform
- [ ] Kustomize overlays or a Helm chart for multiple environments
- [ ] Remote Terraform state and a cloud-cluster variant (EKS / GKE)

---

## Author

**Ritesh Mahara**
GitHub: [@Jamessshhh](https://github.com/Jamessshhh)

---

## License

Released under the [MIT License](LICENSE).

<div align="center">
<sub>If you find this useful, a ⭐ on the repo is much appreciated.</sub>
</div>
