#!/bin/bash
set -e

if ! docker network inspect airgap-net >/dev/null 2>&1; then
    echo "🕸️ Creating isolated airgap-net network (no masquerade)..."
    docker network create \
      --opt "com.docker.network.bridge.enable_ip_masquerade=false" \
      airgap-net
else
    echo "✅ airgap-net network already exists."
fi

if ! docker network inspect zot-kind >/dev/null 2>&1; then
    echo "🕸️ Creating isolated zot-kind network (no masquerade)..."
    docker network create \
      --opt "com.docker.network.bridge.enable_ip_masquerade=false" \
      --internal \
      zot-kind
else
    echo "✅ zot-kind network already exists."
fi