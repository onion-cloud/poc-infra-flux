#!/bin/bash
set -e

if docker network inspect airgap-net >/dev/null 2>&1; then
    echo "🗑️ Removing airgap-net network..."
    docker network rm airgap-net
else
    echo "✅ airgap-net network not found, skipping."
fi