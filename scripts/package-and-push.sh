#!/bin/bash
set -e

# Use localhost with the mapped port (Kind extraPortMappings)
REGISTRY="localhost:5000"

if [ -z "$2" ]; then
    echo "Usage: $0 <directory> <repository_name>"
    exit 1
fi


DIR=$1
REPO=$2
TAG=$(date +%Y%m%d%H%M%S)

echo "🔍 Detected Registry: $REGISTRY"
echo "📂 Target Directory: $DIR"
echo "📦 Target Repository: $REPO"


# Change detection logic
echo "🔍 Checking for changes in $DIR..."
CURRENT_HASH=$(find "$DIR" -type f -not -name ".last_push_hash" -print0 | sort -z | xargs -0 sha1sum | sha1sum | awk '{print $1}')
HASH_FILE="$DIR/.last_push_hash"

if [ -f "$HASH_FILE" ] && [ "$(cat "$HASH_FILE")" == "$CURRENT_HASH" ]; then
    echo "✅ No changes detected in $DIR. Skipping push."
    # exit 0
fi

echo "📦 Packaging and pushing $DIR to $REGISTRY/$REPO:$TAG..."

flux push artifact oci://$REGISTRY/$REPO:$TAG \
    --path="$DIR" \
    --source="$(git remote get-url origin 2>/dev/null || echo "local")" \
    --revision="$(git rev-parse HEAD 2>/dev/null || echo "local")"

# Also tag as latest
flux push artifact oci://$REGISTRY/$REPO:latest \
    --path="$DIR" \
    --source="$(git remote get-url origin 2>/dev/null || echo "local")" \
    --revision="$(git rev-parse HEAD 2>/dev/null || echo "local")"

# Update hash file
echo "$CURRENT_HASH" > "$HASH_FILE"

echo "✅ Pushed successfully!"


