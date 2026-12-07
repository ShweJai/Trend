#!/bin/bash
# Install Prometheus + Grafana on the EKS cluster (run where kubectl points at devops-eks)
set -euo pipefail
GRAFANA_PASSWORD="${GRAFANA_PASSWORD:?set GRAFANA_PASSWORD}"
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
  --namespace monitoring --create-namespace \
  -f "$(dirname "$0")/values.yaml" \
  --set grafana.adminPassword="$GRAFANA_PASSWORD" \
  --wait --timeout 10m
kubectl -n monitoring get pods,svc
