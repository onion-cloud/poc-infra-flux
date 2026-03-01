#!/bin/bash
set -e

echo "🔧 Bootstrapping FluxCD in OCI mode..."

# Ensure Flux CLI is installed
if ! command -v flux &> /dev/null; then
    echo "📥 Flux CLI not found. Installing..."
    curl -s https://fluxcd.io/install.sh | sudo bash
fi

# Check if Flux is already installed in cluster
if kubectl get ns flux-system &> /dev/null; then
    echo "✅ Flux is already installed in the cluster. Skipping installation."
else
    echo "🆕 Installing Flux components..."
    flux install --toleration-keys=node-role.kubernetes.io/control-plane
fi


# We will configure the OCIRepository once we have something to push
echo "✅ FluxCD ready for OCI reconciliation."

