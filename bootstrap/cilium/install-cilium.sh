#!/bin/bash
set -e

echo "🕸️ Installing Cilium CNI..."

# Add Cilium Helm repo (we'll use the official repo URL, but images will be pulled via Zot mirror)
helm repo add cilium https://helm.cilium.io/
helm repo update

# Install Cilium
# We rely on the global mirror configuration in Kind to redirect quay.io/cilium/cilium to zot:5000/v2/mirror/quay/cilium/cilium
# No need to override image.repository if mirrors work, but explicit override is safer if mirrors are "flaky" or for explicit dependency tracking.
# Zot mirror path for quay.io is /v2/mirror/quay
# So quay.io/cilium/cilium becomes zot:5000/v2/mirror/quay/cilium/cilium

helm upgrade --install cilium cilium/cilium \
   --version 1.19.0 \
   --namespace cilium-system \
   --create-namespace \
   --set ipam.mode=kubernetes \
   --set kubeProxyReplacement=true \
   --set devices=eth0 \
   --set ipv4.nativeRoutingCIDR=10.244.0.0/16 \
   --set k8sServiceHost=infra-poc-control-plane \
   --set k8sServicePort=6443 \
   --set image.useDigest=false \
   --set operator.image.useDigest=false \
   --set hubble.relay.image.useDigest=false \
   --set hubble.ui.image.useDigest=false \
   --set envoy.image.useDigest=false

echo "⏳ Waiting for Cilium to be ready..."
kubectl -n cilium-system rollout status ds/cilium --timeout=300s
kubectl -n cilium-system rollout status deploy/cilium-operator --timeout=300s

echo "✅ Cilium installed and ready!"
