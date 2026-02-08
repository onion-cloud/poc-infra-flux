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
  KIND_EXPERIMENTAL_DOCKER_NETWORK=${ZOT_NETWORK} kind create cluster --name "${CLUSTER_NAME}" --config "${CONFIG_PATH}" --wait 5m --retain
fi

kubectl cluster-info --context "kind-${CLUSTER_NAME}"
