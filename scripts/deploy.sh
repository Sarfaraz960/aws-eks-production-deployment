#!/usr/bin/env bash
set -euo pipefail
: "${AWS_REGION:=ap-south-1}"
: "${CLUSTER_NAME:=eks-production-demo}"
: "${IMAGE_REPOSITORY:?Set IMAGE_REPOSITORY to your ECR URI}"
: "${IMAGE_TAG:=latest}"
aws eks update-kubeconfig --region "$AWS_REGION" --name "$CLUSTER_NAME"
helm upgrade --install eks-demo ./helm/eks-demo \
  --set image.repository="$IMAGE_REPOSITORY" \
  --set image.tag="$IMAGE_TAG" \
  --wait --timeout 5m
kubectl get pods,svc,hpa
