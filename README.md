# Trend – React app on AWS EKS with Terraform and Jenkins

The pre-built React (Vite) app in `dist/` runs in an Nginx container on **port 3000**, is built and pushed to **Docker Hub** by a **Jenkins declarative pipeline**, and is deployed to **AWS EKS** with `kubectl`. Infrastructure is defined in **Terraform**.

## Live

| | |
|---|---|
| App (Kubernetes LoadBalancer) | http://acb0134d2c3644b80844be4b3fc30f4d-13888d651a7dec19.elb.us-east-1.amazonaws.com:3000 |
| LoadBalancer ARN | `arn:aws:elasticloadbalancing:us-east-1:379269295894:loadbalancer/net/acb0134d2c3644b80844be4b3fc30f4d/13888d651a7dec19` |
| Docker Hub image | `nithishraja1611/trend` |
| Jenkins | http://184.197.37.26:8080 (restricted to the admin IP) |

## Repository layout

| Path | What it is |
|---|---|
| `dist/` | Pre-built React app |
| `Dockerfile`, `nginx.conf` | Non-root Nginx serving `dist/` on port 3000, SPA routing, `/healthz` |
| `.dockerignore`, `.gitignore` | Keep the image and the repo clean (no Terraform state or keys) |
| `terraform/` | VPC, IAM, EC2 with Jenkins, EKS cluster |
| `k8s/` | Namespace, Deployment (2 replicas, probes, limits), Service (AWS NLB) |
| `Jenkinsfile` | Declarative pipeline: build → smoke test → push → deploy |

## 1. Docker

```bash
docker build -t trend .
docker run -d -p 3000:3000 trend
curl http://localhost:3000/healthz   # ok
```

## 2. Terraform

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # set admin_cidr to your IP/32
terraform init
terraform plan
terraform apply
```

Creates:
- **VPC** `10.0.0.0/16`: two public subnets in two AZs, no NAT gateway (lower cost), tagged for Kubernetes load balancers.
- **EKS** `devops-eks`: managed node group of 2 × t3.medium, control-plane logs (api, audit, authenticator) to CloudWatch, add-ons (VPC CNI, CoreDNS, kube-proxy, Pod Identity, metrics-server, CloudWatch Observability).
- **IAM**: the Jenkins instance role, allowed only `eks:DescribeCluster`, plus an EKS access entry so it can run `kubectl`.
- **EC2 with Jenkins**: Ubuntu 24.04 t3.small with an Elastic IP. Boot script installs Docker, Jenkins LTS, plugins (Git, GitHub, Pipeline, Docker, Docker Pipeline, Kubernetes, Kubernetes CLI), AWS CLI, kubectl, Helm, and creates the `trend` pipeline job.
- **Security group**: SSH only from `admin_cidr`; Jenkins UI from `admin_cidr` and GitHub webhook ranges.

Confirm the cluster is running:

```bash
aws eks update-kubeconfig --region us-east-1 --name devops-eks
kubectl get nodes
```

## 3. Docker Hub

Repository `nithishraja1611/trend` (tags: build number and `latest`). The `jenkins` user on the Jenkins server is logged in to Docker Hub, so no password is stored in Jenkins or in this repo.

## 4. Jenkins pipeline

GitHub webhook `http://184.197.37.26:8080/github-webhook/` triggers the `trend` job on every push to `main`.

| Stage | What happens |
|---|---|
| Build image | `docker build` tagged with the build number and `latest` |
| Smoke test | Runs the image and checks `/healthz` and the page title |
| Push to Docker Hub | `docker push` both tags |
| Deploy to EKS | `kubectl apply` namespace, deployment (image tag filled in), service; waits for the rollout |

## 5. Kubernetes

`k8s/service.yaml` is `type: LoadBalancer` with an AWS **Network Load Balancer** listening on port 3000.

```bash
kubectl -n trend get deploy,pods,svc
aws elbv2 describe-load-balancers --query "LoadBalancers[?contains(DNSName, '<lb-dns-prefix>')].LoadBalancerArn"
```

## 6. Monitoring

Prometheus and Grafana (open source) from the `kube-prometheus-stack` Helm chart, in namespace `monitoring` (`monitoring/values.yaml`, `monitoring/install.sh`). Grafana is exposed through its own load balancer, reachable only from the admin IP; its built-in Kubernetes dashboards show cluster, node and pod health. Container logs and metrics also go to CloudWatch through the CloudWatch Observability add-on.

```bash
GRAFANA_PASSWORD=... bash monitoring/install.sh
```

## Screenshots

See [`screenshots/`](screenshots/).

## Tear down

```bash
kubectl delete -f k8s/          # removes the load balancer first
cd terraform && terraform destroy
```
