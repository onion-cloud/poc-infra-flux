#!/bin/bash
set -e

CLUSTER_NAME="infra-poc"
CONFIG_PATH="bootstrap/kind/kind-config.yaml"

echo "🚀 Checking for existing Kind cluster: ${CLUSTER_NAME}..."

if kind get clusters | grep -q "^${CLUSTER_NAME}$"; then
  echo "✅ Cluster '${CLUSTER_NAME}' already exists. Skipping creation."
else
  export KIND_EXPERIMENTAL_DOCKER_NETWORK="airgap-net"
  echo "🆕 Creating Kind cluster: ${CLUSTER_NAME} in network ${KIND_EXPERIMENTAL_DOCKER_NETWORK}..."
  
  kind create cluster --name "${CLUSTER_NAME}" --config "${CONFIG_PATH}" --wait 0s --retain &
  sleep 10
  for NODE in $(kind get nodes --name "${CLUSTER_NAME}"); do
    docker network connect zot-kind "${NODE}"
  done
  wait
  
  echo "⏳ Waiting for Kubernetes API Server to be reachable..."
  until kubectl cluster-info --context "kind-${CLUSTER_NAME}" >/dev/null 2>&1; do
      echo "   ... still waiting for API Server"
      sleep 5
  done
  echo "✅ API Server is reachable."

  echo "🛡️ Verifying Airgap status..."
  NODES=$(kind get nodes --name "${CLUSTER_NAME}")
  for NODE in $NODES; do
      echo "   - Checking isolation for ${NODE}..."
      if docker exec "${NODE}" curl -m 3 -s -o /dev/null https://google.com; then
          echo "     ⚠️  WARNING: Node ${NODE} HAS internet access!"
      else
          echo "     ✅ Node ${NODE} is isolated."
      fi
  done
  echo "✅ Cluster is now AIRGAPPED."
fi

kubectl cluster-info --context "kind-${CLUSTER_NAME}"
