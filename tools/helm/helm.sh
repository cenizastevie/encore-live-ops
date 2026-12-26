#!/bin/sh
# Usage: tools/helm/helm.sh <any helm arguments>
# Runs Helm inside a container against the local kind cluster, so no Helm
# binary is needed on the host (Windows Application Control blocks helm.exe).
#
# Relative paths (values files, charts) resolve from the directory you run it in.
# stdin is not forwarded, so `-f -` is unsupported; pass a real file instead.
set -eu

# Keep in sync with the Helm version used for staging. Digest pins the exact bytes.
IMAGE="alpine/helm:4.3.2@sha256:a3b9d617c0c30a6c488cebb429c4ba83995a26dc2184599af5fd408a361b2e67"
CLUSTER="${KIND_CLUSTER:-encore}"

# --internal points at the control-plane container name, which the container
# can resolve on the "kind" Docker network (127.0.0.1 would be the container itself).
KUBECONFIG_DATA="$(kind get kubeconfig --name "$CLUSTER" --internal)"

# pwd -W gives a Windows-style path on Git Bash; fall back to plain pwd elsewhere.
WORKDIR="$(pwd -W 2>/dev/null || pwd)"

# MSYS_NO_PATHCONV stops Git Bash from rewriting /work into a Windows path.
# The kubeconfig is written inside the container only, never to the host.
MSYS_NO_PATHCONV=1 docker run --rm \
    --network kind \
    -e KUBECONFIG_DATA="$KUBECONFIG_DATA" \
    -v "$WORKDIR:/work" \
    -w /work \
    --entrypoint sh \
    "$IMAGE" \
    -c 'printf "%s" "$KUBECONFIG_DATA" > /tmp/kubeconfig && KUBECONFIG=/tmp/kubeconfig exec helm "$@"' \
    helm "$@"
