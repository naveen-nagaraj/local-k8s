# Kubernetes Learning Guide

A practical guide for learning Kubernetes using your local minikube cluster.

---

## Table of Contents

1. [Core Concepts](#core-concepts)
2. [Architecture Overview](#architecture-overview)
3. [Essential kubectl Commands](#essential-kubectl-commands)
4. [Working with Pods](#working-with-pods)
5. [Services & Networking](#services--networking)
6. [ConfigMaps & Secrets](#configmaps--secrets)
7. [Deployments & Scaling](#deployments--scaling)
8. [Debugging & Troubleshooting](#debugging--troubleshooting)
9. [Local Development Workflow](#local-development-workflow)
10. [Quick Reference Cheatsheet](#quick-reference-cheatsheet)

---

## Core Concepts

### What is Kubernetes?

Kubernetes (K8s) is a container orchestration platform that automates deployment, scaling, and management of containerized applications.

### Key Terms

| Term | Description |
|------|-------------|
| **Cluster** | A set of machines (nodes) running Kubernetes |
| **Node** | A single machine in the cluster (physical or virtual) |
| **Pod** | Smallest deployable unit; one or more containers sharing network/storage |
| **Deployment** | Manages pod replicas and rolling updates |
| **Service** | Stable network endpoint to access pods |
| **Namespace** | Virtual cluster for resource isolation |
| **ConfigMap** | Store non-sensitive configuration data |
| **Secret** | Store sensitive data (passwords, tokens) |
| **Volume** | Persistent storage for pods |
| **Label** | Key-value pairs for organizing resources |
| **Selector** | Query to select resources by labels |

### Resource Hierarchy

```
Cluster
├── Namespace (logical isolation)
│   ├── Deployment (manages ReplicaSets)
│   │   └── ReplicaSet (manages Pods)
│   │       └── Pod (runs Containers)
│   ├── Service (network access to Pods)
│   ├── ConfigMap (configuration)
│   └── Secret (sensitive data)
└── Node (physical/virtual machine)
```

---

## Architecture Overview

### Kubernetes Cluster Architecture

```mermaid
graph TB
    subgraph "Control Plane"
        API[API Server]
        ETCD[(etcd)]
        SCHED[Scheduler]
        CM[Controller Manager]
    end
    
    subgraph "Worker Node 1"
        KUBELET1[Kubelet]
        PROXY1[Kube Proxy]
        subgraph "Pods"
            POD1[Pod A]
            POD2[Pod B]
        end
    end
    
    subgraph "Worker Node 2"
        KUBELET2[Kubelet]
        PROXY2[Kube Proxy]
        subgraph "Pods "
            POD3[Pod C]
            POD4[Pod D]
        end
    end
    
    API --> ETCD
    API --> SCHED
    API --> CM
    KUBELET1 --> API
    KUBELET2 --> API
    PROXY1 --> API
    PROXY2 --> API
```

### Pod Lifecycle

```mermaid
stateDiagram-v2
    [*] --> Pending: Pod created
    Pending --> Running: Scheduled & containers started
    Running --> Succeeded: All containers completed (Jobs)
    Running --> Failed: Container crashed
    Running --> Unknown: Node communication lost
    Failed --> Running: Restart policy kicks in
    Succeeded --> [*]
    Failed --> [*]: Restart limit reached
```

### Service Types

```mermaid
graph LR
    subgraph "Service Types"
        CIP[ClusterIP<br/>Internal only]
        NP[NodePort<br/>External via node port]
        LB[LoadBalancer<br/>Cloud provider LB]
    end
    
    CLIENT[External Client] --> NP
    CLIENT --> LB
    POD1[Pod] --> CIP
    CIP --> POD2[Target Pods]
    NP --> POD2
    LB --> POD2
```

### Deployment & Scaling

```mermaid
graph TB
    DEP[Deployment<br/>nginx, replicas: 3]
    RS[ReplicaSet<br/>Manages pod count]
    
    DEP --> RS
    RS --> POD1[Pod 1]
    RS --> POD2[Pod 2]
    RS --> POD3[Pod 3]
    
    SVC[Service] --> POD1
    SVC --> POD2
    SVC --> POD3
```

---

## Essential kubectl Commands

### Context & Configuration

```bash
# View current context
kubectl config current-context

# List all contexts
kubectl config get-contexts

# Switch context
kubectl config use-context local-k8s

# View cluster info
kubectl cluster-info
```

### Viewing Resources

```bash
# List resources (pods, services, deployments, etc.)
kubectl get pods                    # All pods in current namespace
kubectl get pods -n fluentbit       # Pods in specific namespace
kubectl get pods -A                 # Pods in all namespaces
kubectl get pods -o wide            # More details (IP, node)
kubectl get pods -o yaml            # Full YAML output
kubectl get pods -w                 # Watch for changes

# Common resources
kubectl get nodes                   # Cluster nodes
kubectl get namespaces              # All namespaces
kubectl get deployments             # Deployments
kubectl get services                # Services
kubectl get configmaps              # ConfigMaps
kubectl get secrets                 # Secrets
kubectl get all                     # Most resources

# Describe (detailed info)
kubectl describe pod <pod-name>
kubectl describe node <node-name>
kubectl describe service <svc-name>
```

### Creating & Applying Resources

```bash
# Apply from file (create or update)
kubectl apply -f deployment.yaml
kubectl apply -f k8s/                # Apply all files in directory

# Create namespace
kubectl create namespace myapp

# Create from command line
kubectl create deployment nginx --image=nginx
kubectl create service clusterip nginx --tcp=80:80
```

### Deleting Resources

```bash
# Delete specific resource
kubectl delete pod <pod-name>
kubectl delete deployment <name>
kubectl delete -f deployment.yaml

# Delete all in namespace
kubectl delete all --all -n myapp

# Delete namespace (and everything in it)
kubectl delete namespace myapp
```

### Logs & Debugging

```bash
# View pod logs
kubectl logs <pod-name>
kubectl logs <pod-name> -f              # Follow/stream logs
kubectl logs <pod-name> --tail=100      # Last 100 lines
kubectl logs <pod-name> -c <container>  # Specific container
kubectl logs -l app=nginx               # By label selector

# Execute commands in pod
kubectl exec -it <pod-name> -- /bin/sh
kubectl exec -it <pod-name> -- bash
kubectl exec <pod-name> -- ls /app

# Port forwarding
kubectl port-forward pod/<pod-name> 8080:80
kubectl port-forward svc/<svc-name> 8080:80
kubectl port-forward deployment/<name> 8080:80
```

### Labels & Selectors

```bash
# Add label
kubectl label pod <pod-name> environment=dev

# Remove label
kubectl label pod <pod-name> environment-

# Select by label
kubectl get pods -l app=nginx
kubectl get pods -l 'app in (nginx,apache)'
kubectl get pods -l app=nginx,environment=prod
```

---

## Working with Pods

### Pod YAML Structure

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: my-pod
  namespace: default
  labels:
    app: my-app
    environment: dev
spec:
  containers:
    - name: main-container
      image: nginx:1.21
      ports:
        - containerPort: 80
      env:
        - name: MY_VAR
          value: "hello"
      resources:
        requests:
          memory: "64Mi"
          cpu: "100m"
        limits:
          memory: "128Mi"
          cpu: "200m"
      livenessProbe:
        httpGet:
          path: /health
          port: 80
        initialDelaySeconds: 10
        periodSeconds: 5
      readinessProbe:
        httpGet:
          path: /ready
          port: 80
        initialDelaySeconds: 5
        periodSeconds: 3
  restartPolicy: Always
```

### Multi-Container Pod

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: multi-container
spec:
  containers:
    - name: app
      image: my-app:latest
      ports:
        - containerPort: 8080
    - name: sidecar
      image: log-collector:latest
      volumeMounts:
        - name: shared-logs
          mountPath: /var/log/app
  volumes:
    - name: shared-logs
      emptyDir: {}
```

### Quick Pod Commands

```bash
# Run a temporary pod for debugging
kubectl run debug --image=busybox -it --rm -- /bin/sh
kubectl run curl --image=curlimages/curl -it --rm -- sh

# Test DNS resolution
kubectl run dns-test --image=busybox -it --rm -- nslookup kubernetes

# Test connectivity to a service
kubectl run curl-test --image=curlimages/curl -it --rm -- \
  curl http://my-service.my-namespace.svc.cluster.local
```

---

## Services & Networking

### Service Types Explained

| Type | Use Case | Access |
|------|----------|--------|
| **ClusterIP** | Internal communication | Only within cluster |
| **NodePort** | Development/testing | `<NodeIP>:<NodePort>` |
| **LoadBalancer** | Production (cloud) | External IP from cloud provider |
| **ExternalName** | External service alias | DNS CNAME |

### ClusterIP Service

```yaml
apiVersion: v1
kind: Service
metadata:
  name: my-service
spec:
  type: ClusterIP        # Default type
  selector:
    app: my-app          # Matches pod labels
  ports:
    - port: 80           # Service port
      targetPort: 8080   # Pod port
```

### NodePort Service

```yaml
apiVersion: v1
kind: Service
metadata:
  name: my-nodeport
spec:
  type: NodePort
  selector:
    app: my-app
  ports:
    - port: 80
      targetPort: 8080
      nodePort: 30080    # External port (30000-32767)
```

### DNS in Kubernetes

Services get DNS names automatically:

```
<service-name>.<namespace>.svc.cluster.local

Examples:
- my-service.default.svc.cluster.local
- fluentbit-http-server.fluentbit.svc.cluster.local
```

Short forms (within same namespace):
```
my-service
my-service.default
```

### Port Forwarding (Local Development)

```bash
# Forward local port to pod
kubectl port-forward pod/my-pod 8080:80

# Forward to service (recommended)
kubectl port-forward svc/my-service 8080:80

# Multiple ports
kubectl port-forward svc/my-service 8080:80 9090:9090

# Listen on all interfaces
kubectl port-forward --address 0.0.0.0 svc/my-service 8080:80
```

---

## ConfigMaps & Secrets

### ConfigMap

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: app-config
data:
  # Simple key-value
  DATABASE_HOST: "localhost"
  DATABASE_PORT: "5432"
  
  # Multi-line file
  app.properties: |
    server.port=8080
    logging.level=INFO
```

### Using ConfigMap in Pod

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: app
spec:
  containers:
    - name: app
      image: my-app
      # As environment variables
      envFrom:
        - configMapRef:
            name: app-config
      # Or specific keys
      env:
        - name: DB_HOST
          valueFrom:
            configMapKeyRef:
              name: app-config
              key: DATABASE_HOST
      # As files
      volumeMounts:
        - name: config-volume
          mountPath: /etc/config
  volumes:
    - name: config-volume
      configMap:
        name: app-config
```

### Secret

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: db-credentials
type: Opaque
data:
  # Base64 encoded values
  username: YWRtaW4=        # echo -n "admin" | base64
  password: cGFzc3dvcmQ=    # echo -n "password" | base64
```

### Creating Secrets via CLI

```bash
# From literal values
kubectl create secret generic db-creds \
  --from-literal=username=admin \
  --from-literal=password=secret

# From file
kubectl create secret generic tls-certs \
  --from-file=cert.pem \
  --from-file=key.pem
```

---

## Deployments & Scaling

### Deployment YAML

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: my-app
  labels:
    app: my-app
spec:
  replicas: 3
  selector:
    matchLabels:
      app: my-app
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 1
      maxUnavailable: 0
  template:
    metadata:
      labels:
        app: my-app
    spec:
      containers:
        - name: app
          image: my-app:v1.0.0
          ports:
            - containerPort: 8080
          resources:
            requests:
              cpu: "100m"
              memory: "128Mi"
            limits:
              cpu: "200m"
              memory: "256Mi"
```

### Scaling

```bash
# Scale deployment
kubectl scale deployment my-app --replicas=5

# Autoscale based on CPU
kubectl autoscale deployment my-app --min=2 --max=10 --cpu-percent=80
```

### Rolling Updates

```bash
# Update image
kubectl set image deployment/my-app app=my-app:v2.0.0

# Check rollout status
kubectl rollout status deployment/my-app

# View rollout history
kubectl rollout history deployment/my-app

# Rollback to previous version
kubectl rollout undo deployment/my-app

# Rollback to specific revision
kubectl rollout undo deployment/my-app --to-revision=2

# Restart all pods
kubectl rollout restart deployment/my-app
```

---

## Debugging & Troubleshooting

### Common Issues & Solutions

```mermaid
flowchart TD
    START[Pod not running?] --> CHECK_STATUS{Check status}
    
    CHECK_STATUS -->|Pending| PENDING[kubectl describe pod]
    PENDING --> RESOURCES{Resource issue?}
    RESOURCES -->|Yes| FIX_RES[Increase resources or scale cluster]
    RESOURCES -->|No| SCHEDULING[Check node selectors/taints]
    
    CHECK_STATUS -->|ImagePullBackOff| IMAGE[Image issue]
    IMAGE --> CHECK_IMAGE[Verify image name/tag exists]
    CHECK_IMAGE --> CHECK_AUTH[Check image pull secrets]
    
    CHECK_STATUS -->|CrashLoopBackOff| CRASH[Container crashing]
    CRASH --> LOGS[kubectl logs pod-name]
    LOGS --> APP_FIX[Fix application error]
    
    CHECK_STATUS -->|Running but not ready| READY[Readiness probe failing]
    READY --> CHECK_PROBE[Check probe configuration]
    CHECK_PROBE --> CHECK_APP[Verify app health endpoint]
```

### Debugging Commands

```bash
# Pod not starting
kubectl describe pod <pod-name>      # Check events section
kubectl get events --sort-by='.lastTimestamp'

# Container crashing
kubectl logs <pod-name>              # Current logs
kubectl logs <pod-name> --previous   # Previous container logs

# Test from inside cluster
kubectl run debug --image=busybox -it --rm -- /bin/sh

# Check resource usage
kubectl top nodes
kubectl top pods

# Check networking
kubectl get endpoints <service-name>
kubectl exec <pod> -- nslookup <service-name>
kubectl exec <pod> -- wget -qO- <service-name>:<port>

# View all events
kubectl get events -A --sort-by='.lastTimestamp'
```

### Common Status Meanings

| Status | Meaning | Action |
|--------|---------|--------|
| `Pending` | Waiting for scheduling | Check resources, node availability |
| `ContainerCreating` | Pulling image, setting up | Wait or check events |
| `Running` | Container(s) running | Check readiness if not ready |
| `ImagePullBackOff` | Can't pull image | Check image name, registry auth |
| `CrashLoopBackOff` | Container keeps crashing | Check logs for errors |
| `Error` | Container failed to start | Check logs and describe |
| `Completed` | Job finished successfully | Normal for Jobs |
| `Terminating` | Being deleted | Wait or force delete |

---

## Local Development Workflow

### Using This Local Cluster

```bash
# 1. Start cluster
~/local-k8s/setup.sh start

# 2. Deploy services
~/local-k8s/setup.sh fluentbit deploy
~/local-k8s/setup.sh fluentbit forward

# 3. Check status
~/local-k8s/setup.sh fluentbit status

# 4. Test
~/local-k8s/setup.sh fluentbit test

# 5. View logs
~/local-k8s/setup.sh fluentbit logs

# 6. Stop when done
~/local-k8s/setup.sh stop
```

### Loading Local Images

When developing locally, you may need to load images into minikube:

```bash
# Pull image via podman (bypasses DNS issues in minikube)
podman pull my-image:latest

# Load into minikube
minikube -p local-k8s image load my-image:latest

# Or use the helper
~/local-k8s/setup.sh load-image my-image:latest
```

### Iterating on Changes

```bash
# 1. Make changes to your ConfigMap
vim services/fluentbit/k8s/configmap.yaml

# 2. Apply changes
kubectl apply -f services/fluentbit/k8s/configmap.yaml

# 3. Restart to pick up changes
~/local-k8s/setup.sh fluentbit restart

# 4. Verify
~/local-k8s/setup.sh fluentbit logs
```

---

## Quick Reference Cheatsheet

### Most Used Commands

```bash
# VIEWING
kubectl get pods -A                  # All pods, all namespaces
kubectl get all -n <namespace>       # All resources in namespace
kubectl describe pod <name>          # Detailed pod info
kubectl logs -f <pod>                # Stream logs

# DEBUGGING
kubectl exec -it <pod> -- /bin/sh    # Shell into pod
kubectl port-forward svc/<svc> 8080:80  # Access service locally
kubectl run debug --image=busybox -it --rm -- sh  # Debug pod

# MODIFYING
kubectl apply -f <file.yaml>         # Create/update resource
kubectl delete -f <file.yaml>        # Delete resource
kubectl scale deploy/<name> --replicas=3  # Scale
kubectl rollout restart deploy/<name>     # Restart pods

# CLUSTER
kubectl config current-context       # Current cluster
kubectl cluster-info                 # Cluster details
kubectl top nodes                    # Node resource usage
kubectl top pods                     # Pod resource usage
```

### Resource Abbreviations

| Full Name | Short | Example |
|-----------|-------|---------|
| pods | po | `kubectl get po` |
| services | svc | `kubectl get svc` |
| deployments | deploy | `kubectl get deploy` |
| configmaps | cm | `kubectl get cm` |
| secrets | - | `kubectl get secrets` |
| namespaces | ns | `kubectl get ns` |
| nodes | no | `kubectl get no` |
| replicasets | rs | `kubectl get rs` |
| persistentvolumeclaims | pvc | `kubectl get pvc` |

### Output Formats

```bash
kubectl get pods -o wide             # Extra columns
kubectl get pods -o yaml             # Full YAML
kubectl get pods -o json             # Full JSON
kubectl get pods -o name             # Just names
kubectl get pods -o jsonpath='{.items[*].metadata.name}'  # Custom
```

### Useful Aliases (add to ~/.zshrc)

```bash
alias k='kubectl'
alias kgp='kubectl get pods'
alias kgpa='kubectl get pods -A'
alias kgs='kubectl get svc'
alias kgd='kubectl get deploy'
alias kd='kubectl describe'
alias kl='kubectl logs -f'
alias ke='kubectl exec -it'
alias kaf='kubectl apply -f'
alias kdf='kubectl delete -f'
```

---

## Further Learning

- [Official Kubernetes Documentation](https://kubernetes.io/docs/home/)
- [Kubernetes the Hard Way](https://github.com/kelseyhightower/kubernetes-the-hard-way)
- [CKAD Exercises](https://github.com/dgkanatsios/CKAD-exercises)

---

*Last updated: April 2026*
