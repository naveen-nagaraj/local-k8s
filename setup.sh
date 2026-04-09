#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/common.sh"

print_banner() {
    echo "╔═══════════════════════════════════════════╗"
    echo "║         Local Kubernetes Setup            ║"
    echo "╚═══════════════════════════════════════════╝"
    echo ""
}

usage() {
    echo "Usage: $0 <command> [options]"
    echo ""
    echo "Cluster Commands:"
    echo "  start         Start the minikube cluster"
    echo "  stop          Stop the minikube cluster"
    echo "  delete        Delete the minikube cluster"
    echo "  status        Show cluster status"
    echo "  load-image    Load a container image into minikube"
    echo ""
    echo "Service Commands:"
    echo "  services      List available services"
    echo "  <service>     Run a service command (e.g., fluentbit deploy)"
    echo ""
    echo "Examples:"
    echo "  $0 start                    # Start the cluster"
    echo "  $0 fluentbit deploy         # Deploy Fluent Bit service"
    echo "  $0 fluentbit logs           # View Fluent Bit logs"
    echo "  $0 fluentbit status         # Check Fluent Bit status"
    echo "  $0 load-image nginx:latest  # Load an image into minikube"
    echo ""
}

main() {
    print_banner
    
    case "${1:-help}" in
        start)
            check_prereqs
            start_cluster
            ;;
        stop)
            # Stop all services first
            for service_dir in "$SERVICES_DIR"/*/; do
                if [ -f "${service_dir}service.sh" ]; then
                    local service_name=$(basename "$service_dir")
                    run_service_cmd "$service_name" stop 2>/dev/null || true
                fi
            done
            stop_cluster
            ;;
        delete)
            # Stop all services first
            for service_dir in "$SERVICES_DIR"/*/; do
                if [ -f "${service_dir}service.sh" ]; then
                    local service_name=$(basename "$service_dir")
                    run_service_cmd "$service_name" stop 2>/dev/null || true
                fi
            done
            delete_cluster
            ;;
        status)
            cluster_status
            ;;
        load-image)
            shift
            load_image "$@"
            ;;
        services)
            list_services
            ;;
        help|--help|-h)
            usage
            ;;
        *)
            # Check if it's a service command
            local service="$1"
            local service_script="$SERVICES_DIR/$service/service.sh"
            
            if [ -f "$service_script" ]; then
                shift
                run_service_cmd "$service" "$@"
            else
                log_error "Unknown command: $1"
                echo ""
                usage
                exit 1
            fi
            ;;
    esac
}

main "$@"
