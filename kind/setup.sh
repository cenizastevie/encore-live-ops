#!/bin/sh
# Usage: kind/setup.sh
# Creates the local kind cluster if it is missing, then ensures the project's
# namespaces exist. Safe to re-run: existing clusters and namespaces are left alone.
set -eu

CLUSTER="${KIND_CLUSTER:-encore}"
CONTEXT="kind-$CLUSTER"
REPO_ROOT="$(git rev-parse --show-toplevel)"

# Namespaces this project needs. Add new ones here (e.g. encore).
NAMESPACES="strimzi-operator kafka elastic-operator elastic"

if kind get clusters | grep -qx "$CLUSTER"; then
    echo "kind cluster '$CLUSTER' already exists, skipping create."
else
    kind create cluster --config "$REPO_ROOT/kind/kind-config.yaml"
fi

for ns in $NAMESPACES; do
    # Rendering with --dry-run and applying makes this idempotent; a plain
    # `kubectl create namespace` errors if the namespace already exists.
    kubectl create namespace "$ns" --context "$CONTEXT" --dry-run=client -o yaml \
        | kubectl apply --context "$CONTEXT" -f -
done

kubectl get nodes --context "$CONTEXT"
kubectl get ns --context "$CONTEXT"
