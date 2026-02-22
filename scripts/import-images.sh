#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 /path/to/matrix-images-YYYYmmdd_HHMMSS.tar"
  exit 1
fi

IMAGE_TAR="$1"

if [[ ! -f "${IMAGE_TAR}" ]]; then
  echo "Image archive not found: ${IMAGE_TAR}"
  exit 1
fi

echo "Loading images from ${IMAGE_TAR}"
docker image load -i "${IMAGE_TAR}"
echo "Done."
