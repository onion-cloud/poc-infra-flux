#!/bin/bash
set -e

echo "📦 Installing Zot Registry (External Container)..."


# Ensure 'airgap-net' network exists
if ! docker network inspect airgap-net >/dev/null 2>&1; then
    echo "⚠️ 'airgap-net' network not found. Creating it..."
    docker network create \
      --opt "com.docker.network.bridge.enable_ip_masquerade=false" \
      airgap-net
fi

echo "🚀 Starting Zot container..."
docker compose -f "$(dirname "$0")/docker-compose.yaml" up -d

docker network connect zot-kind zot

echo "⏳ Waiting for Zot to be healthy..."
# Simple check for port 30500 (mapped to 5000 in compose)
timeout 30 bash -c 'until echo > /dev/tcp/localhost/5001; do sleep 1; done'

echo "✅ Zot installed."
echo "   - Internal (Kind): http://zot:5000"
echo "   - External (Host): http://localhost:5000"

