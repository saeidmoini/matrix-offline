#!/usr/bin/env bash
set -euo pipefail

BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUT_DIR="${BASE_DIR}/images"
OUT_FILE="${OUT_DIR}/matrix-images-$(date +%Y%m%d_%H%M%S).tar"

mkdir -p "${OUT_DIR}"

images=(
  "postgres@sha256:97ff59a4e30e08d1c11bdcd9455e7832368c0572b576c9092cde2df4ae5552a3"
  "matrixdotorg/synapse@sha256:657cfa115c71701d188f227feb9d1c0fcd2213b26fcc1afd6c647ba333582634"
  "vectorim/element-web@sha256:827ae9ebea5ec0eeb487660f4f04e5789b666667f17a0d63b5c0e4ad8b9b9ca1"
  "nginx@sha256:15e96e59aa3b0aada3a121296e3bce117721f42d88f5f64217ef4b18f458c6ab"
)

echo "Saving images to ${OUT_FILE}"
docker image save -o "${OUT_FILE}" "${images[@]}"
ls -lh "${OUT_FILE}"
echo "Done."
