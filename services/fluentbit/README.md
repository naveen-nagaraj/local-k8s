# Fluent Bit Service

HTTP-based log/metrics receiver for local development.

## Endpoints

| Port | Purpose |
|------|---------|
| 4000 | MCP Metering (marketplace-mcp-gateway) |
| 4010 | App Metrics |
| 4020 | Marketplace Events |
| 2020 | Health Check |
| 2021 | Prometheus Metrics |

## Commands

```bash
# From ~/local-k8s
./setup.sh fluentbit deploy   # Deploy to cluster
./setup.sh fluentbit forward  # Start port-forward
./setup.sh fluentbit status   # Check status
./setup.sh fluentbit logs     # Tail logs
./setup.sh fluentbit test     # Send test payload
./setup.sh fluentbit restart  # Restart after config changes
./setup.sh fluentbit delete   # Remove from cluster
```

## Configuration for marketplace-mcp-gateway

Add to `application-local.properties`:

```properties
fluent-bit.enabled=true
fluent-bit.scheme=http
fluent-bit.host=localhost
fluent-bit.port=4000
fluent-bit.path=/
```

## Modifying Configuration

1. Edit `k8s/configmap.yaml`
2. Apply: `kubectl apply -f k8s/configmap.yaml`
3. Restart: `./setup.sh fluentbit restart`

## Troubleshooting

### Image pull issues
```bash
./setup.sh load-image fluent/fluent-bit:3.0
./setup.sh fluentbit restart
```

### Port-forward not working
```bash
./setup.sh fluentbit forward
```
