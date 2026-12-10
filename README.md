# Kubernetes Production Deployment on AWS | EKS, Docker, Terraform, Helm, Prometheus, Grafana

Portfolio-ready DevOps project: Terraform provisions an AWS VPC and EKS cluster; Docker packages a Flask service; Helm deploys the service and HPA; Prometheus/Grafana provide monitoring; GitHub Actions demonstrates CI/CD using AWS OIDC.

> **Cost warning:** EKS control plane, EC2 worker nodes, NAT Gateway, load balancers, EBS and data transfer can incur charges. This is not a guaranteed AWS Free Tier project. Create a budget before provisioning and run `terraform destroy` when finished.

## Architecture

```text
Developer -> GitHub Actions -> Docker build -> Amazon ECR
Terraform -> VPC + subnets + NAT + EKS + managed node group
Helm -> Kubernetes Deployment + Service + HPA -> Flask application
Prometheus -> Grafana dashboards
```

## Repository layout

- `app/`: Flask app, Prometheus metrics and Dockerfile
- `terraform/`: AWS VPC and EKS infrastructure
- `helm/eks-demo/`: Deployment, Service and HPA chart
- `monitoring/`: kube-prometheus-stack values
- `scripts/`: ECR build/push and Helm deployment
- `.github/workflows/ci-cd.yml`: CI smoke tests and deployment workflow

## Prerequisites

AWS account/IAM permissions for EKS, EC2, VPC, IAM, ECR and CloudFormation; AWS CLI v2; Terraform >= 1.6; kubectl; Helm 3; Docker; Git.

Configure AWS credentials:

```bash
aws configure
aws sts get-caller-identity
```

## 1. Provision EKS with Terraform

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars; select an EKS version currently supported in your region.
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
aws eks update-kubeconfig --region ap-south-1 --name eks-production-demo
kubectl get nodes
```

The example uses ap-south-1, two availability zones, one NAT Gateway and two t3.medium worker nodes. Adjust size, count, Kubernetes version and budget. The example EKS API endpoint currently allows 0.0.0.0/0; restrict it to your trusted IP before real use.

## 2. Build and push the app to ECR

From the repository root:

```bash
bash scripts/build-and-push.sh
```

The script creates an ECR repository if missing, enables scan-on-push, builds and pushes the image.

## 3. Deploy with Helm

```bash
export IMAGE_REPOSITORY="<account-id>.dkr.ecr.ap-south-1.amazonaws.com/eks-production-demo"
export IMAGE_TAG=latest
export AWS_REGION=ap-south-1
export CLUSTER_NAME=eks-production-demo
bash scripts/deploy.sh
kubectl get deployments,pods,svc,hpa
kubectl describe hpa eks-demo
kubectl logs deployment/eks-demo
kubectl port-forward svc/eks-demo 8080:80
```

Test `http://localhost:8080`, `/health`, `/ready` and `/metrics`.

## 4. Install Prometheus and Grafana

```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
  --namespace monitoring --create-namespace \
  -f monitoring/values-kube-prometheus-stack.yaml
kubectl -n monitoring port-forward svc/monitoring-grafana 3000:80
```

Open `http://localhost:3000`. Retrieve the generated Grafana password:

```bash
kubectl get secret -n monitoring monitoring-grafana \
  -o jsonpath='{.data.admin-password}' | base64 --decode; echo
```

The application exposes Prometheus metrics at `/metrics`. Configure a ServiceMonitor or scrape job for application-specific metrics.

## 5. Enable and test HPA

Install Metrics Server if it is not available:

```bash
helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/
helm repo update
helm upgrade --install metrics-server metrics-server/metrics-server --namespace kube-system
kubectl top nodes
kubectl top pods
kubectl get hpa -w
```

The chart configures CPU target 70%, minimum 2 and maximum 6 replicas. Metrics Server must be available for CPU-based scaling.

## 6. Configure GitHub Actions CI/CD

Create an AWS IAM role trusted by GitHub Actions OIDC with least-privilege permissions for ECR push and EKS deployment. In repository Settings configure:

- Secret `AWS_ROLE_ARN`: IAM role ARN trusted for this repository and main branch.
- Variables `AWS_REGION`, `EKS_CLUSTER_NAME`, and `ECR_REPOSITORY`.
- Grant the role ECR push access and EKS Kubernetes access through the EKS access-entry/RBAC mechanism.

On pull requests the workflow runs smoke tests and a Docker build. On pushes to main it builds an image tagged with the commit SHA, pushes it to ECR and deploys with Helm. Avoid long-lived AWS access keys in GitHub secrets.

## Troubleshooting

```bash
kubectl get pods -A
kubectl describe pod <pod-name>
kubectl logs <pod-name> --previous
kubectl get events --sort-by=.metadata.creationTimestamp
kubectl get endpoints
kubectl top pods
helm list -A
terraform state list
```

## Cleanup

```bash
helm uninstall eks-demo
helm uninstall monitoring -n monitoring
cd terraform
terraform destroy
```

Check for leftover ECR images/repositories, load balancers, EBS volumes, NAT Gateways and Elastic IPs. Remove billable resources you no longer need.

## Security and production hardening

- Restrict the EKS API endpoint to trusted CIDRs; do not use 0.0.0.0/0 in production.
- Use IAM roles for service accounts or EKS Pod Identity, not static keys in Pods.
- Store secrets in Secrets Manager or SSM Parameter Store with least privilege.
- Pin images by immutable digest; scan and sign images.
- Add TLS, ingress controls, network policies, PodDisruptionBudgets and resource quotas as appropriate.
- Use encrypted remote Terraform state and locking; never commit state or credentials.
- Configure AWS Budgets and billing alerts before provisioning.

## Resume-ready project description

**Kubernetes Production Deployment on AWS | AWS EKS, Docker, Terraform, Helm, Prometheus, Grafana**

- Provisioned an AWS EKS-based Kubernetes environment using Terraform and deployed containerized applications using Docker and Helm charts.
- Configured Horizontal Pod Autoscaling (HPA) to scale application Pods based on CPU utilization.
- Implemented health/readiness probes and exposed Prometheus metrics for observability.
- Installed Prometheus and Grafana using Helm to monitor Kubernetes and application metrics.
- Implemented GitHub Actions CI/CD with smoke tests, AWS OIDC authentication, immutable ECR image tags and Helm deployment.

Only claim infrastructure and monitoring as completed experience after actually deploying and testing them.
