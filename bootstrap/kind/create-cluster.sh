#!/bin/bash
set -e

CLUSTER_NAME="infra-poc"
CONFIG_PATH="bootstrap/kind/kind-config.yaml"

echo "🚀 Checking for existing Kind cluster: ${CLUSTER_NAME}..."

if kind get clusters | grep -q "^${CLUSTER_NAME}$"; then
  echo "✅ Cluster '${CLUSTER_NAME}' already exists. Skipping creation."
else
  ZOT_NETWORK=$( docker inspect zot | jq '.[]|.NetworkSettings.Networks|keys[0]' -r )
  echo "🆕 Creating Kind cluster: ${CLUSTER_NAME} in ${ZOT_NETWORK}..."
  KIND_EXPERIMENTAL_DOCKER_NETWORK=${ZOT_NETWORK} kind create cluster --name "${CLUSTER_NAME}" --config "${CONFIG_PATH}" --wait 0s --retain

  echo "⏳ Waiting for Kubernetes API Server to be reachable..."
  # Wait for the API server to answer (even if nodes are NotReady)
  TIMEOUT=300
  START_TIME=$(date +%s)
  until kubectl cluster-info --context "kind-${CLUSTER_NAME}" >/dev/null 2>&1; do
      CURRENT_TIME=$(date +%s)
      ELAPSED_TIME=$((CURRENT_TIME - START_TIME))
      if [ $ELAPSED_TIME -ge $TIMEOUT ]; then
          echo "❌ Timed out waiting for API Server."
          exit 1
      fi
      echo "   ... still waiting ($ELAPSED_TIME/${TIMEOUT}s)"
      sleep 5
  done
  echo "✅ API Server is reachable."

  echo "🛡️ Configuring Airgap (removing default gateway from nodes)..."
  # Get all node names for this cluster
  NODES=$(kind get nodes --name "${CLUSTER_NAME}")
  for NODE in $NODES; do
      # Remove default route to block internet access
      # We must ensure we don't block the Docker network (which is local).
      # ip route del default usually does the trick for internet while keeping local subnet.
      echo "   - Isolating ${NODE}..."
      # Add explicit route for Service CIDR (Kind default: 10.96.0.0/12) via eth0
      # so that traffic to ClusterIPs (like kubernetes 10.96.0.1) doesn't get dropped when default route is gone.
      docker exec "${NODE}" ip route add 10.96.0.0/12 dev eth0 || echo "     ⚠️  Service route already exists."
      docker exec "${NODE}" ip route del default || echo "     ⚠️  Default route missing or already deleted."
  done
  echo "✅ Cluster is now AIRGAPPED."

fi


kubectl cluster-info --context "kind-${CLUSTER_NAME}"
