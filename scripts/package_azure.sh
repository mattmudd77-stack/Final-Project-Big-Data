#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
rm -f build/musillion.zip
# Source-only package: Azure installs Linux-compatible dependencies and builds it.
zip -q -r build/musillion.zip app package.json package-lock.json data/genres.json
echo "Created build/musillion.zip"
