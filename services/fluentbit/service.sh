#!/bin/bash
# Fluent Bit service management for local-k8s

# Get service directory - works whether sourced or executed directly
if [ -n "${BASH_SOURCE[0]}" ]; then
    SERVICE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
else
    SERVICE_DIR="$(cd "$(dirname "$0")" && pwd)"
fi

SERVICE_NAME="fluentbit"
NAMESPACE="fluentbit"
PID_FILE="$SERVICE_DIR/.port-forward.pid"

# Source common functions if not already loaded (for direct execution)
if ! type log_info &>/dev/null; then
    LOCAL_K8S_ROOT="$(cd "$SERVICE_DIR/../.." && pwd)"
    source "$LOCAL_K8S_ROOT/lib/common.sh"
fi

# Deploy Fluent Bit
deploy() {
    log_info "Deploying Fluent Bit..."
    
    if ! is_cluster_running; then
        log_error "Cluster is not running. Start it first with: ./setup.sh start"
        return 1
    fi
    
    kubectl apply -f "$SERVICE_DIR/k8s/namespace.yaml"
    kubectl apply -f "$SERVICE_DIR/k8s/configmap.yaml"
    kubectl apply -f "$SERVICE_DIR/k8s/deployment.yaml"
    kubectl apply -f "$SERVICE_DIR/k8s/service.yaml"
    
    log_info "Waiting for Fluent Bit pod to be ready..."
    if ! kubectl wait --for=condition=ready pod -l app=fluentbit-http-server -n "$NAMESPACE" --timeout=120s 2>/dev/null; then
        log_warn "Pod not ready yet. Checking status..."
        kubectl get pods -n "$NAMESPACE"
        
        # Check if it's an image pull issue
        if kubectl get pods -n "$NAMESPACE" -o jsonpath='{.items[0].status.containerStatuses[0].state.waiting.reason}' 2>/dev/null | grep -q "ImagePull"; then
            log_warn "Image pull issue detected. Trying to load image via podman..."
            load_image "fluent/fluent-bit:3.0"
            kubectl rollout restart deployment/fluentbit-http-server -n "$NAMESPACE"
            kubectl wait --for=condition=ready pod -l app=fluentbit-http-server -n "$NAMESPACE" --timeout=120s
        fi
    fi
    
    log_success "Fluent Bit deployed"
}

# Start port-forward
forward() {
    log_info "Starting port-forward for Fluent Bit..."
    
    # Kill existing port-forward if any
    stop_forward
    
    if ! is_cluster_running; then
        log_error "Cluster is not running"
        return 1
    fi
    
    kubectl port-forward -n "$NAMESPACE" svc/fluentbit-http-server \
        4000:4000 4010:4010 4020:4020 2020:2020 2021:2021 \
        --address 0.0.0.0 &>/dev/null &
    local pid=$!
    echo "$pid" > "$PID_FILE"
    
    sleep 2
    if kill -0 "$pid" 2>/dev/null; then
        log_success "Port-forward started (PID: $pid)"
    else
        log_error "Port-forward failed to start"
        rm -f "$PID_FILE"
        return 1
    fi
}

# Stop port-forward
stop_forward() {
    if [ -f "$PID_FILE" ]; then
        local pid
        pid=$(cat "$PID_FILE")
        if kill -0 "$pid" 2>/dev/null; then
            log_info "Stopping port-forward (PID: $pid)..."
            kill "$pid" 2>/dev/null || true
        fi
        rm -f "$PID_FILE"
    fi
}

# Show status
status() {
    echo ""
    log_info "Fluent Bit Status"
    echo "─────────────────────────────────────"
    
    if ! is_cluster_running; then
        log_warn "Cluster is not running"
        return 0
    fi
    
    kubectl get pods -n "$NAMESPACE" 2>/dev/null || log_warn "Namespace not found"
    
    echo ""
    log_info "Port-Forward Status"
    echo "─────────────────────────────────────"
    if [ -f "$PID_FILE" ]; then
        local pid
        pid=$(cat "$PID_FILE")
        if kill -0 "$pid" 2>/dev/null; then
            log_success "Port-forward running (PID: $pid)"
        else
            log_warn "Port-forward not running (stale PID file)"
        fi
    else
        log_warn "Port-forward not running"
    fi
    
    echo ""
    log_info "Endpoints (via localhost)"
    echo "─────────────────────────────────────"
    echo "  MCP Metering: http://localhost:4000/"
    echo "  App Metrics:  http://localhost:4010/"
    echo "  Events:       http://localhost:4020/"
    echo "  Health Check: http://localhost:2020/"
    echo "  Prometheus:   http://localhost:2021/metrics"
}

# View logs
logs() {
    kubectl logs -f -l app=fluentbit-http-server -n "$NAMESPACE"
}

# Restart deployment
restart() {
    log_info "Restarting Fluent Bit..."
    stop_forward
    kubectl rollout restart deployment/fluentbit-http-server -n "$NAMESPACE"
    kubectl wait --for=condition=ready pod -l app=fluentbit-http-server -n "$NAMESPACE" --timeout=120s
    forward
    status
}

# Test endpoint
test_endpoint() {
    log_info "Testing MCP metering endpoint..."
    curl -sS -X POST "http://localhost:4000/" \
        -H "Content-Type: application/json" \
        -d '{"data":{"payload_type":"test","account_id":"12345","timestamp":"'$(date -u +%Y-%m-%dT%H:%M:%SZ)'"}}'
    echo ""
    log_success "Payload sent. Check logs with: ./setup.sh fluentbit logs"
}

# Stop service (stop port-forward only, don't delete deployment)
stop() {
    stop_forward
    log_success "Fluent Bit port-forward stopped"
}

# Delete service
delete() {
    stop_forward
    log_info "Deleting Fluent Bit deployment..."
    kubectl delete -f "$SERVICE_DIR/k8s/" --ignore-not-found=true
    log_success "Fluent Bit deleted"
}

# Usage
usage() {
    echo "Fluent Bit Service Commands:"
    echo ""
    echo "  deploy   - Deploy Fluent Bit to cluster"
    echo "  forward  - Start port-forward for localhost access"
    echo "  status   - Show service status and endpoints"
    echo "  logs     - Tail Fluent Bit logs"
    echo "  test     - Send test payload"
    echo "  restart  - Restart deployment and port-forward"
    echo "  stop     - Stop port-forward"
    echo "  delete   - Delete Fluent Bit from cluster"
    echo ""
    echo "Examples:"
    echo "  ./setup.sh fluentbit deploy"
    echo "  ./setup.sh fluentbit logs"
}

# Main
case "${1:-help}" in
    deploy)  deploy ;;
    forward) forward ;;
    status)  status ;;
    logs)    logs ;;
    test)    test_endpoint ;;
    restart) restart ;;
    stop)    stop ;;
    delete)  delete ;;
    help|--help|-h) usage ;;
    *)
        log_error "Unknown command: $1"
        usage
        exit 1
        ;;
esac
