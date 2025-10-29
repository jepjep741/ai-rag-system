# AI RAG System - Kubernetes Edition

Production-ready Kubernetes deployment of the AI RAG system using Minikube for local development and testing.

## 🚀 Features

- **Kubernetes Native** - Full Kubernetes deployment with manifests and Helm charts
- **Minikube Support** - Local Kubernetes cluster for development
- **Persistent Storage** - Data persistence with PVCs
- **Scalable** - Horizontal pod autoscaling support
- **Load Balancing** - Service discovery and load balancing
- **Ingress** - External access via Ingress controller
- **Monitoring Ready** - Prometheus/Grafana integration support

## 📋 Prerequisites

- Linux, macOS, or Windows (with WSL2)
- 8GB RAM minimum (16GB recommended)
- 40GB free disk space
- Virtualization enabled in BIOS

## 🎯 Quick Start

```bash
# 1. Install Minikube and dependencies
cd kubernetes
chmod +x *.sh
./minikube-install.sh

# 2. Deploy AI RAG system
./k8s-deploy.sh

# 3. Access the UI
minikube service open-webui -n ai-rag
# Or use port-forwarding: http://localhost:3000
```

## 📦 Installation

### Step 1: Install Minikube

```bash
./minikube-install.sh
```

This script will:
- Install kubectl
- Install Minikube
- Install Helm
- Configure Minikube with optimal settings
- Start the cluster
- Enable required addons

### Step 2: Deploy the System

#### Option A: Using kubectl (Manifests)

```bash
# Deploy all resources
kubectl apply -f manifests/

# Or use the deployment script
./k8s-deploy.sh
# Select option 1
```

#### Option B: Using Helm

```bash
# Install with Helm
helm install ai-rag ./helm/ai-rag \
  --namespace ai-rag \
  --create-namespace

# Or use the deployment script
./k8s-deploy.sh
# Select option 2
```

### Step 3: Access the Services

```bash
# Option 1: Via NodePort
minikube service open-webui -n ai-rag

# Option 2: Via Port Forwarding
kubectl port-forward -n ai-rag service/open-webui 3000:8080
# Access: http://localhost:3000

# Option 3: Via Ingress
echo "$(minikube ip) ai-rag.local" | sudo tee -a /etc/hosts
# Access: http://ai-rag.local
```

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────┐
│                   Ingress                       │
│                (ai-rag.local)                   │
└────────────────┬────────────────────────────────┘
                 │
    ┌────────────┴──────────────┐
    │                           │
┌───▼────┐  ┌──────────┐  ┌────▼────┐  ┌─────────┐
│OpenWebUI│  │  Ollama  │  │ChromaDB │  │ Qdrant  │
│  (UI)   │◄─┤  (LLM)   │  │(Vector) │  │(Vector) │
└─────────┘  └──────────┘  └─────────┘  └─────────┘
    │            │              │            │
┌───▼────────────▼──────────────▼────────────▼───┐
│           Persistent Volume Claims              │
└─────────────────────────────────────────────────┘
```

## 📁 Project Structure

```
kubernetes/
├── manifests/                  # Kubernetes manifests
│   ├── namespace.yaml          # Namespace definition
│   ├── ollama-deployment.yaml  # Ollama LLM service
│   ├── open-webui-deployment.yaml # Web UI
│   ├── chromadb-deployment.yaml   # ChromaDB vector store
│   ├── qdrant-deployment.yaml     # Qdrant vector store
│   └── ingress.yaml               # Ingress rules
├── helm/                       # Helm charts
│   └── ai-rag/
│       ├── Chart.yaml         # Chart metadata
│       ├── values.yaml        # Default values
│       └── templates/         # Kubernetes templates
├── minikube-install.sh        # Minikube installation
├── k8s-deploy.sh             # Deployment script
├── k8s-manage.sh             # Management script
└── README.md                 # This file
```

## 🛠️ Management

### Using the Management Script

```bash
./k8s-manage.sh
```

Features:
- 📊 Show status
- 🚀 Start/stop system
- 📜 View logs
- 🔌 Port forwarding
- 📥 Load models
- 📈 Resource monitoring
- 🔄 Restart pods
- 📦 Scale deployments
- 💾 Backup data

### Common Commands

```bash
# Check pod status
kubectl get pods -n ai-rag

# View logs
kubectl logs -n ai-rag <pod-name>

# Execute commands in pods
kubectl exec -n ai-rag <pod-name> -- <command>

# Scale deployment
kubectl scale deployment open-webui --replicas=3 -n ai-rag

# Update resources
kubectl apply -f manifests/

# Delete everything
kubectl delete namespace ai-rag
```

## 🔧 Configuration

### Helm Values

Edit `helm/ai-rag/values.yaml`:

```yaml
# Resource limits
ollama:
  resources:
    requests:
      memory: "4Gi"
      cpu: "2"
    limits:
      memory: "8Gi"
      cpu: "4"

# Storage size
persistence:
  size: 20Gi

# Service type
service:
  type: NodePort  # or LoadBalancer, ClusterIP

# Enable GPU (if available)
gpu:
  enabled: true
  nvidia:
    enabled: true
```

### Environment Variables

Configure in manifests or Helm values:

```yaml
env:
  OLLAMA_HOST: "0.0.0.0"
  OLLAMA_KEEP_ALIVE: "24h"
  CHUNK_SIZE: "1500"
  TOP_K: "5"
```

## 🚀 Production Deployment

### For Production Use

1. **Use a real Kubernetes cluster** (EKS, GKE, AKS, or self-managed)
2. **Enable authentication** in Open WebUI
3. **Configure proper Ingress** with TLS/SSL
4. **Setup monitoring** (Prometheus + Grafana)
5. **Configure backups** for persistent volumes
6. **Set resource limits** appropriately
7. **Use production storage classes**

### Scaling Considerations

```yaml
# Horizontal Pod Autoscaler
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: ai-rag-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: open-webui
  minReplicas: 1
  maxReplicas: 10
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
```

## 🔍 Troubleshooting

### Pods Not Starting

```bash
# Check pod status
kubectl describe pod <pod-name> -n ai-rag

# Check events
kubectl get events -n ai-rag

# Check logs
kubectl logs <pod-name> -n ai-rag
```

### Storage Issues

```bash
# Check PVC status
kubectl get pvc -n ai-rag

# Check available storage
kubectl get storageclass
```

### Network Issues

```bash
# Test service connectivity
kubectl run test-pod --image=busybox -it --rm --restart=Never -- wget -O- http://open-webui.ai-rag:8080

# Check service endpoints
kubectl get endpoints -n ai-rag
```

### Minikube Specific

```bash
# Increase resources
minikube stop
minikube config set memory 16384
minikube config set cpus 8
minikube start

# Access service via tunnel
minikube tunnel

# View dashboard
minikube dashboard
```

## 📊 Monitoring

### Enable Metrics Server

```bash
minikube addons enable metrics-server
kubectl top nodes
kubectl top pods -n ai-rag
```

### Prometheus & Grafana (Optional)

```bash
# Install Prometheus
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm install prometheus prometheus-community/kube-prometheus-stack -n monitoring --create-namespace

# Access Grafana
kubectl port-forward -n monitoring service/prometheus-grafana 3001:80
# Login: admin/prom-operator
```

## 🔒 Security

- Use NetworkPolicies to restrict pod communication
- Enable RBAC for fine-grained access control
- Use Secrets for sensitive data
- Enable Pod Security Policies
- Regular security updates

## 🚮 Cleanup

```bash
# Delete deployment
kubectl delete namespace ai-rag

# Stop Minikube
minikube stop

# Delete Minikube cluster
minikube delete

# Clean up local data
rm -rf ~/.minikube
```

## 📚 References

- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Minikube Documentation](https://minikube.sigs.k8s.io/docs/)
- [Helm Documentation](https://helm.sh/docs/)
- [Ollama Documentation](https://ollama.ai/docs)

## ⚠️ Known Issues

1. **Minikube on macOS with M1/M2**: Use Docker Desktop or Colima as driver
2. **WSL2 on Windows**: Ensure WSL2 backend is properly configured
3. **Large model downloads**: May timeout - increase timeoutSeconds in probes

## 📝 License

MIT License - See LICENSE file in the root directory

---

**For issues and support, please check the troubleshooting section or open an issue in the repository.**