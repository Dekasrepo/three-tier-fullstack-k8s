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

# Values are passed directly from the process environment to kubectl.
# The generated manifest is streamed to the API and is not written to disk.
kubectl create secret generic "${SECRET_NAME}" \
  --namespace "${NAMESPACE}" \
  --from-literal=API_KEY="${API_KEY}" \
  --from-literal=MONGO_URI="${MONGO_URI}" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "Kubernetes Secret '${SECRET_NAME}' applied in namespace '${NAMESPACE}'."
