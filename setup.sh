#!/usr/bin/env bash

set -euo pipefail

# --------------------------------------------------
# Configuration
# --------------------------------------------------

CLUSTER_NAME="demo"
NAMESPACE="demo"
RELEASE_NAME="demo"

IMAGE_REPOSITORY="dilip555/eb-demo-app"
IMAGE_TAG="0.0.1"

INGRESS_MANIFEST="https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.13.2/deploy/static/provider/kind/deploy.yaml"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# --------------------------------------------------
# Helper functions
# --------------------------------------------------

log() {
    echo
    echo "==> $1"
}

error() {
    echo
    echo "ERROR: $1"
    exit 1
}

# --------------------------------------------------
# 1. Check required tools
# --------------------------------------------------

log "Checking required tools"

for cmd in docker kind kubectl helm; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        error "$cmd is not installed or not available in PATH"
    fi
done

log "All required tools are available"

# --------------------------------------------------
# 2. Create or reuse kind cluster
# --------------------------------------------------

if kind get clusters | grep -qx "$CLUSTER_NAME"; then

    log "Kind cluster '$CLUSTER_NAME' already exists - reusing it"

else

    log "Creating kind cluster '$CLUSTER_NAME'"

    TEMP_KIND_CONFIG="$(mktemp)"

    cat > "$TEMP_KIND_CONFIG" <<EOF
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4

nodes:
  - role: control-plane
    extraPortMappings:
      - containerPort: 80
        hostPort: 80
        protocol: TCP
      - containerPort: 443
        hostPort: 443
        protocol: TCP
EOF

    kind create cluster \
        --name "$CLUSTER_NAME" \
        --config "$TEMP_KIND_CONFIG"

    rm -f "$TEMP_KIND_CONFIG"

fi

# --------------------------------------------------
# 3. Install / reuse ingress-nginx
# --------------------------------------------------

log "Installing/reconciling ingress-nginx"

kubectl apply \
    -f "$INGRESS_MANIFEST"

log "Waiting for ingress-nginx controller"

kubectl rollout status \
    deployment/ingress-nginx-controller \
    --namespace ingress-nginx \
    --timeout=180s

# --------------------------------------------------
# 4. Build Docker image
# --------------------------------------------------

log "Building application image"

docker build \
    -t "${IMAGE_REPOSITORY}:${IMAGE_TAG}" \
    "$SCRIPT_DIR/service"

# --------------------------------------------------
# 5. Load image into kind
# --------------------------------------------------

log "Loading image into kind"

kind load docker-image \
    "${IMAGE_REPOSITORY}:${IMAGE_TAG}" \
    --name "$CLUSTER_NAME"

# --------------------------------------------------
# 6. Create or reuse namespace
# --------------------------------------------------

log "Creating/reusing namespace '$NAMESPACE'"

kubectl create namespace "$NAMESPACE" \
    --dry-run=client \
    -o yaml | kubectl apply -f -

# --------------------------------------------------
# 7. Install / upgrade Helm release
# --------------------------------------------------

log "Installing/upgrading Helm release '$RELEASE_NAME'"

helm upgrade --install \
    "$RELEASE_NAME" \
    "$SCRIPT_DIR/chart" \
    --namespace "$NAMESPACE" \
    --set image.repository="$IMAGE_REPOSITORY" \
    --set image.tag="$IMAGE_TAG"

# --------------------------------------------------
# 8. Wait for application
# --------------------------------------------------

log "Waiting for application deployment"

kubectl rollout status \
    deployment/"$RELEASE_NAME" \
    --namespace "$NAMESPACE" \
    --timeout=180s

# --------------------------------------------------
# 9. Final status
# --------------------------------------------------

echo
echo "=============================================="
echo " Setup completed successfully"
echo "=============================================="
echo

echo "Cluster:"
kind get clusters

echo
echo "Pods:"
kubectl get pods -n "$NAMESPACE"

echo
echo "Service:"
kubectl get svc -n "$NAMESPACE"

echo
echo "Ingress:"
kubectl get ingress -n "$NAMESPACE"

echo
echo "Application:"
echo "  curl http://demo.local/"
echo
echo "Health check:"
echo "curl http://demo.local/healthz"
echo
