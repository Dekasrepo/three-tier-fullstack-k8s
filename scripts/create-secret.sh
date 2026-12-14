#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="${NAMESPACE:-user-app}"
SECRET_NAME="${SECRET_NAME:-user-app-secret}"

: "${API_KEY:?Set API_KEY to a unique, high-entropy value before running this script}"
: "${MONGO_URI:?Set MONGO_URI to the intended MongoDB connection string before running this script}"

if ! command -v kubectl >/dev/null 2>&1; then
  echo "ERROR: kubectl is required." >&2
  exit 1
fi

if ! kubectl get namespace "${NAMESPACE}" >/dev/null 2>&1; then
  echo "ERROR: Namespace '${NAMESPACE}' does not exist. Create it first." >&2
  exit 1
fi

# Feed values through stdin rather than command-line arguments, and stream
# the generated manifest directly to the Kubernetes API without writing it
# to disk.
printf 'API_KEY=%s\nMONGO_URI=%s\n' "${API_KEY}" "${MONGO_URI}" | \
  kubectl create secret generic "${SECRET_NAME}" \
    --namespace "${NAMESPACE}" \
    --from-env-file=/dev/stdin \
    --dry-run=client -o yaml | kubectl apply -f -

echo "Kubernetes Secret '${SECRET_NAME}' applied in namespace '${NAMESPACE}'."
