#!/bin/bash
set -e

echo "📦 Installing Zot Registry (External Container)..."


# Ensure 'kind' network exists
if ! docker network inspect kind >/dev/null 2>&1; then
    echo "⚠️ 'kind' network not found. Creating it..."
    docker network create kind
fi

echo "🚀 Starting Zot container..."
docker compose -f "$(dirname "$0")/docker-compose.yaml" up -d

echo "⏳ Waiting for Zot to be healthy..."
# Simple check for port 30500 (mapped to 5000 in compose)
timeout 30 bash -c 'until echo > /dev/tcp/localhost/5000; do sleep 1; done'

echo "✅ Zot installed."
echo "   - Internal (Kind): http://zot:5000"
echo "   - External (Host): http://localhost:5000"

