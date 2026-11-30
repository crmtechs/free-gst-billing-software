#!/usr/bin/env bash
set -euo pipefail

# Free GST Billing Software - Docker Upgrade Script
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DIR"

TARGET_VERSION="${1:-latest}"

echo "============================================================"
echo " Free GST Billing Software - Docker Upgrade"
echo "============================================================"
echo "Directory: $DIR"

echo "1. Fetching latest releases and tags..."
git fetch --all --tags --prune

if [ "$TARGET_VERSION" = "latest" ]; then
  # Find latest semver tag
  LATEST_TAG=$(git tag -l 'v*' --sort=-v:refname | head -n 1)
  if [ -z "$LATEST_TAG" ]; then
    LATEST_TAG="origin/main"
  fi
  TARGET="$LATEST_TAG"
else
  TARGET="$TARGET_VERSION"
fi

CURRENT_COMMIT=$(git rev-parse HEAD)
echo "Current version: $(git describe --tags --always 2>/dev/null || git rev-parse --short HEAD)"
echo "Target version:  $TARGET"

echo "2. Checking out $TARGET..."
# Stash local Docker modifications if any
STASHED=0
if ! git diff-index --quiet HEAD --; then
  git stash push -m "Pre-upgrade local modifications"
  STASHED=1
fi

git checkout "$TARGET"

if [ "$STASHED" -eq 1 ]; then
  echo "Re-applying container modifications..."
  if ! git stash pop; then
    echo "ERROR: Merge conflicts encountered while restoring local modifications."
    echo "Please resolve the conflict markers in server.js and then run 'docker compose build && docker compose up -d'."
    exit 1
  fi
fi

echo "3. Rebuilding Docker image..."
docker compose build

echo "4. Restarting container..."
docker compose up -d

echo "5. Verifying health..."
sleep 3
docker compose ps

echo "============================================================"
echo " Upgrade finished successfully!"
echo "============================================================"
