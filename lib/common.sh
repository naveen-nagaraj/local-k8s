#!/bin/bash
# Common functions for local-k8s management

LOCAL_K8S_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MINIKUBE_PROFILE="local-k8s"
SERVICES_DIR="$LOCAL_K8S_ROOT/services"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[OK]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if minikube cluster is running
is_cluster_running() {
    local status
    status=$(minikube status -p "$MINIKUBE_PROFILE" --format '{{.Host}}' 2>/dev/null || echo "Stopped")
    [ "$status" = "Running" ]
}

# Check prerequisites
check_prereqs() {
    log_info "Checking prerequisites..."
    local missing=()
    
    if ! command -v minikube &> /dev/null; then
        missing+=("minikube (brew install minikube)")
    fi
    
    if ! command -v kubectl &> /dev/null; then
        missing+=("kubectl (brew install kubectl)")
    fi
    
    if ! command -v podman &> /dev/null; then
        missing+=("podman (brew install podman)")
    fi
    
    if [ ${#missing[@]} -gt 0 ]; then
        log_error "Missing prerequisites:"
        for m in "${missing[@]}"; do
            echo "  - $m"
        done
        return 1
    fi
    
    # Check if podman machine is running
    if ! podman machine list --format '{{.Running}}' 2>/dev/null | grep -q "true"; then
        log_warn "Podman machine not running. Starting..."
        podman machine start
    fi
    
    log_success "All prerequisites met"
}

# Start minikube cluster
start_cluster() {
    log_info "Starting minikube cluster..."
    
    if minikube status -p "$MINIKUBE_PROFILE" &> /dev/null; then
        if is_cluster_running; then
            log_success "Cluster is already running"
            return 0
        else
            log_info "Starting existing cluster..."
            minikube start -p "$MINIKUBE_PROFILE"
        fi
    else
        log_info "Creating new minikube cluster..."
        minikube start -p "$MINIKUBE_PROFILE" \
            --driver=podman \
            --container-runtime=containerd \
            --cpus=2 \
            --memory=2048
    fi
    
    kubectl config use-context "$MINIKUBE_PROFILE"
    log_success "Kubectl context set to: $MINIKUBE_PROFILE"
}

# Stop minikube cluster
stop_cluster() {
    log_info "Stopping minikube cluster..."
    minikube stop -p "$MINIKUBE_PROFILE"
    log_success "Cluster stopped"
}

# Delete minikube cluster
delete_cluster() {
    log_info "Deleting minikube cluster..."
    minikube delete -p "$MINIKUBE_PROFILE"
    log_success "Cluster deleted"
}

# Get cluster status
cluster_status() {
    if is_cluster_running; then
        log_success "Cluster is running"
        echo ""
        kubectl get nodes
    else
        log_warn "Cluster is not running"
    fi
}

# Load image into minikube (useful for DNS issues)
load_image() {
    local image="$1"
    if [ -z "$image" ]; then
        log_error "Usage: load_image <image:tag>"
        return 1
    fi
    
    log_info "Pulling image via podman: $image"
    podman pull "$image"
    
    log_info "Loading image into minikube: $image"
    minikube -p "$MINIKUBE_PROFILE" image load "$image"
    
    log_success "Image loaded: $image"
}

# List available services
list_services() {
    log_info "Available services:"
    for service_dir in "$SERVICES_DIR"/*/; do
        if [ -f "${service_dir}service.sh" ]; then
            local service_name=$(basename "$service_dir")
            echo "  - $service_name"
        fi
    done
}

# Run a service command
run_service_cmd() {
    local service="$1"
    shift
    
    local service_script="$SERVICES_DIR/$service/service.sh"
    
    if [ ! -f "$service_script" ]; then
        log_error "Service not found: $service"
        log_info "Available services:"
        list_services
        return 1
    fi
    
    # Execute the service script directly with remaining args
    export LOCAL_K8S_ROOT MINIKUBE_PROFILE SERVICES_DIR
    bash "$service_script" "$@"
}
