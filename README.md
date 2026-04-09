# Local Kubernetes Development Environment

Local minikube-based Kubernetes cluster for running development services.

## Prerequisites

- **minikube**: `brew install minikube`
- **kubectl**: `brew install kubectl`
- **podman**: `brew install podman` (with running machine: `podman machine start`)

## Quick Start

```bash
cd ~/local-k8s
chmod +x setup.sh services/*/service.sh

# Start the cluster
./setup.sh start

# Deploy a service (e.g., Fluent Bit)
./setup.sh fluentbit deploy
./setup.sh fluentbit forward

# Check status
./setup.sh fluentbit status
```

## Directory Structure

```
~/local-k8s/
├── README.md
├── setup.sh              # Main entry point
├── lib/
│   └── common.sh         # Shared functions
└── services/
    └── fluentbit/        # Fluent Bit service
        ├── README.md
        ├── service.sh    # Service management script
        └── k8s/          # Kubernetes manifests
            ├── namespace.yaml
            ├── configmap.yaml
            ├── deployment.yaml
            └── service.yaml
```

## Cluster Commands

| Command | Description |
|---------|-------------|
| `./setup.sh start` | Start the minikube cluster |
| `./setup.sh stop` | Stop the cluster |
| `./setup.sh delete` | Delete the cluster |
| `./setup.sh status` | Show cluster status |
| `./setup.sh services` | List available services |
| `./setup.sh load-image <image>` | Load container image into minikube |

## Service Commands

Each service follows a consistent pattern:

```bash
./setup.sh <service> deploy   # Deploy to cluster
./setup.sh <service> forward  # Start port-forward
./setup.sh <service> status   # Check status
./setup.sh <service> logs     # Tail logs
./setup.sh <service> restart  # Restart deployment
./setup.sh <service> stop     # Stop port-forward
./setup.sh <service> delete   # Remove from cluster
```

## Available Services

### Fluent Bit

HTTP-based log/metrics receiver for testing.

```bash
./setup.sh fluentbit deploy
./setup.sh fluentbit forward
./setup.sh fluentbit test     # Send test payload
./setup.sh fluentbit logs     # View received payloads
```

Endpoints (via localhost):
- `localhost:4000` - MCP Metering
- `localhost:4010` - App Metrics
- `localhost:4020` - Marketplace Events

## Adding New Services

1. Create service directory: `mkdir -p services/myservice/k8s`

2. Create `services/myservice/service.sh`:
```bash
#!/bin/bash
SERVICE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SERVICE_NAME="myservice"
NAMESPACE="myservice"

# Source common functions
if [ -z "$LOCAL_K8S_ROOT" ]; then
    LOCAL_K8S_ROOT="$(cd "$SERVICE_DIR/../.." && pwd)"
    source "$LOCAL_K8S_ROOT/lib/common.sh"
fi

# Implement: deploy, forward, status, logs, restart, stop, delete
```

3. Add Kubernetes manifests in `k8s/`

4. Make executable: `chmod +x services/myservice/service.sh`

## Troubleshooting

### Podman machine not running
```bash
podman machine start
```

### Image pull issues (DNS timeout)
```bash
./setup.sh load-image <image:tag>
./setup.sh <service> restart
```

### Cluster issues
```bash
./setup.sh delete
./setup.sh start
```

### Port conflicts
```bash
lsof -i :<port>
```
