# AI RAG System - OpenShift Edition

Enterprise-ready OpenShift deployment of the AI RAG system using OpenShift Local (CRC) for development and OpenShift Container Platform for production.

## 🚀 Features

- **OpenShift Native** - Full OpenShift deployment with DeploymentConfigs, Routes, and BuildConfigs
- **OpenShift Local (CRC)** - Local OpenShift cluster for development
- **Enterprise Security** - RBAC, SecurityContextConstraints, and network policies
- **Source-to-Image (S2I)** - Build and deploy from source code
- **Operator Support** - Integration with OpenShift operators
- **Template-based Deployment** - Parameterized templates for easy deployment
- **Persistent Storage** - Enterprise storage with dynamic provisioning
- **Route-based Access** - Automatic TLS termination and load balancing
- **Build Pipelines** - CI/CD integration with OpenShift Pipelines
- **Monitoring Ready** - Integration with OpenShift monitoring stack

## 📋 Prerequisites

- Linux, macOS, or Windows (with WSL2)
- 16GB RAM minimum (32GB recommended)
- 50GB free disk space
- Virtualization enabled in BIOS
- Red Hat account (free developer subscription)

## 🎯 Quick Start

```bash
# 1. Install OpenShift Local (CRC)
cd openshift
chmod +x *.sh
./crc-install.sh

# 2. Deploy AI RAG system
./oc-deploy.sh

# 3. Access the UI
oc get route open-webui -n ai-rag
# Access at: https://ai-rag.apps.crc.testing
```

## 📦 Installation

### Step 1: Install OpenShift Local (CRC)

```bash
./crc-install.sh
```

This script will:
- Install OpenShift CLI (oc)
- Install CodeReady Containers (CRC)
- Configure CRC with optimal settings
- Start the OpenShift cluster
- Install recommended operators
- Setup the ai-rag project

### Step 2: Deploy the System

#### Option A: Using Manifests

```bash
# Deploy all resources
oc apply -f manifests/

# Or use the deployment script
./oc-deploy.sh
# Select option 1
```

#### Option B: Using Template

```bash
# Process and apply template
oc process -f templates/ai-rag-template.yaml \
  -p APPLICATION_NAME=ai-rag \
  -p APPLICATION_DOMAIN=ai-rag.apps.crc.testing \
  | oc apply -f -

# Or use the deployment script
./oc-deploy.sh
# Select option 2
```

#### Option C: Full Deployment (Recommended)

```bash
./oc-deploy.sh
# Select option 3 (manifests + operators + builds)
```

### Step 3: Access the Services

```bash
# Get route URLs
oc get routes -n ai-rag

# Access Open WebUI
https://ai-rag.apps.crc.testing

# Port forwarding alternative
oc port-forward -n ai-rag svc/open-webui 8080:8080
# Access: http://localhost:8080
```

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────┐
│                OpenShift Routes                 │
│         (*.apps.crc.testing with TLS)          │
└────────────────┬────────────────────────────────┘
                 │
    ┌────────────┴──────────────┐
    │                           │
┌───▼──────────┐  ┌────────────▼──────────┐
│              │  │                        │
│ DeploymentConfig │  DeploymentConfig    │
│   OpenWebUI   │◄─┤      Ollama          │
│     (UI)      │  │      (LLM)           │
└───────────────┘  └───────────────────────┘
    │                    │
┌───▼────────────────────▼─────────────────┐
│          DeploymentConfigs               │
│    ChromaDB        Qdrant               │
│   (Vector DB)    (Vector DB)            │
└──────────────┬────────────────────────────┘
               │
┌──────────────▼────────────────────────────┐
│      Persistent Volume Claims             │
│        (Dynamic Provisioning)             │
└───────────────────────────────────────────┘
```

## 📁 Project Structure

```
openshift/
├── manifests/                      # OpenShift manifests
│   ├── namespace.yaml              # Project definition
│   ├── rbac.yaml                   # RBAC and SCC
│   ├── imagestreams.yaml          # Image streams
│   ├── buildconfig.yaml           # Build configurations
│   ├── ollama-deploymentconfig.yaml
│   ├── open-webui-deploymentconfig.yaml
│   ├── chromadb-deploymentconfig.yaml
│   ├── qdrant-statefulset.yaml
│   └── routes.yaml                # OpenShift routes
├── templates/                      # OpenShift templates
│   └── ai-rag-template.yaml       # Parameterized template
├── operators/                      # Operator configurations
│   └── operator-subscriptions.yaml
├── crc-install.sh                 # CRC installation script
├── oc-deploy.sh                   # Deployment script
├── oc-manage.sh                   # Management script
└── README.md                      # This file
```

## 🛠️ Management

### Using the Management Script

```bash
./oc-manage.sh
```

Features:
- 📊 Show status
- 🚀 Deploy system
- 🛑 Stop/start system
- 📜 View logs
- 🔌 Port forwarding
- 📥 Load models
- 🔨 Manage builds
- 📦 Scale deployments
- 🔐 Manage secrets
- 🚦 Manage routes
- 📋 Export configuration
- 🔍 Debug pods
- 📊 Monitor events

### Common Commands

```bash
# Check pod status
oc get pods -n ai-rag

# View logs
oc logs -f <pod-name> -n ai-rag

# Execute commands in pods
oc exec -it <pod-name> -n ai-rag -- bash

# Scale deployment
oc scale dc/open-webui --replicas=3 -n ai-rag

# Trigger new deployment
oc rollout latest dc/ollama -n ai-rag

# View build status
oc get builds -n ai-rag
oc logs -f bc/ollama-models-loader -n ai-rag
```

## 🔧 Configuration

### Template Parameters

Edit parameters when processing the template:

```bash
oc process -f templates/ai-rag-template.yaml \
  -p OLLAMA_MEMORY_LIMIT=16Gi \
  -p OLLAMA_CPU_LIMIT=8 \
  -p WEBUI_AUTH=true \
  -p OLLAMA_VOLUME_SIZE=50Gi \
  | oc apply -f -
```

Key parameters:
- `APPLICATION_NAME` - Application name (default: ai-rag)
- `APPLICATION_DOMAIN` - Route domain
- `OLLAMA_MEMORY_LIMIT` - Ollama memory limit
- `WEBUI_AUTH` - Enable authentication
- Storage sizes for each component

### Environment Variables

Configure in DeploymentConfigs:

```yaml
env:
- name: OLLAMA_HOST
  value: "0.0.0.0"
- name: OLLAMA_KEEP_ALIVE
  value: "24h"
- name: CHUNK_SIZE
  value: "1500"
- name: TOP_K
  value: "5"
```

## 🚀 Production Deployment

### For Production OpenShift

1. **Use OpenShift Container Platform** (4.x)
2. **Configure proper authentication** and authorization
3. **Setup TLS certificates** for routes
4. **Configure monitoring** with OpenShift monitoring stack
5. **Setup backup strategy** for persistent volumes
6. **Configure autoscaling** (HPA/VPA)
7. **Use production storage classes**
8. **Implement CI/CD** with OpenShift Pipelines

### Security Considerations

```yaml
# SecurityContextConstraints
- Restricted SCC by default
- Custom SCC for specific requirements
- Network policies for pod isolation
- Secret management with OpenShift secrets
- Service mesh integration for mTLS
```

## 🔍 Troubleshooting

### Pods Not Starting

```bash
# Check pod status
oc describe pod <pod-name> -n ai-rag

# Check events
oc get events -n ai-rag --sort-by='.lastTimestamp'

# Check SCC
oc get pod <pod-name> -n ai-rag -o yaml | grep scc

# Debug pod
oc debug <pod-name> -n ai-rag
```

### Build Issues

```bash
# Check build logs
oc logs -f bc/<buildconfig-name> -n ai-rag

# Start new build
oc start-build <buildconfig-name> -n ai-rag

# Check build status
oc get builds -n ai-rag
```

### Route Issues

```bash
# Check route status
oc describe route <route-name> -n ai-rag

# Get route URL
oc get route <route-name> -n ai-rag -o jsonpath='{.spec.host}'

# Check router logs
oc logs -n openshift-ingress deployment/router-default
```

### CRC Specific

```bash
# Check CRC status
crc status

# Increase resources
crc stop
crc config set memory 32768
crc config set cpus 8
crc start

# Get console credentials
crc console --credentials

# Access console
crc console
```

## 📊 Monitoring

### OpenShift Monitoring

```bash
# Enable user workload monitoring
oc apply -f - <<EOF
apiVersion: v1
kind: ConfigMap
metadata:
  name: cluster-monitoring-config
  namespace: openshift-monitoring
data:
  config.yaml: |
    enableUserWorkload: true
EOF
```

### Custom Metrics

Create ServiceMonitor for Prometheus:

```yaml
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: ai-rag-metrics
  namespace: ai-rag
spec:
  selector:
    matchLabels:
      app: ai-rag
  endpoints:
  - port: metrics
    interval: 30s
```

## 🔒 Security

### RBAC Configuration

- ServiceAccounts for each component
- Role-based access control
- SecurityContextConstraints (SCC)
- Network policies for isolation

### Secret Management

```bash
# Create secrets
oc create secret generic ai-rag-secrets \
  --from-literal=api-key=<key> \
  -n ai-rag

# Mount secrets in pods
volumeMounts:
- name: secrets
  mountPath: /etc/secrets
  readOnly: true
```

## 🚮 Cleanup

```bash
# Delete project (removes everything)
oc delete project ai-rag

# Stop CRC
crc stop

# Delete CRC cluster
crc delete

# Clean up completely
crc cleanup
rm -rf ~/.crc
```

## 📚 OpenShift Features Used

- **DeploymentConfigs** - Advanced deployment strategies
- **Routes** - Automatic TLS and load balancing
- **BuildConfigs** - Source-to-Image builds
- **ImageStreams** - Image management
- **Templates** - Parameterized deployments
- **Operators** - Automated operations
- **SecurityContextConstraints** - Pod security
- **Projects** - Multi-tenancy
- **Service Mesh** - Advanced networking (optional)

## 🔗 Integration Points

### CI/CD Integration

```yaml
# Webhook trigger for builds
oc set triggers bc/ai-rag-custom \
  --from-webhook \
  --from-webhook-allow-env
```

### GitOps with ArgoCD

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: ai-rag
spec:
  source:
    repoURL: https://github.com/your-org/ai-rag-config
    path: openshift/
  destination:
    server: https://kubernetes.default.svc
    namespace: ai-rag
```

## ⚙️ Advanced Configuration

### GPU Support

For GPU nodes in OpenShift:

```yaml
nodeSelector:
  node-role.kubernetes.io/gpu: "true"
resources:
  limits:
    nvidia.com/gpu: 1
```

### Autoscaling

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: ai-rag-hpa
spec:
  scaleTargetRef:
    apiVersion: apps.openshift.io/v1
    kind: DeploymentConfig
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

## ⚠️ Known Issues

1. **CRC Memory Requirements**: Minimum 16GB, 32GB recommended
2. **Pull Secret**: Required from Red Hat (free with developer subscription)
3. **DNS Resolution**: May need to add CRC DNS to /etc/hosts
4. **Storage Performance**: CRC uses hostPath, production needs proper storage classes

## 📝 License

MIT License - See LICENSE file in the root directory

---

**For enterprise support and production deployment guidance, consult Red Hat OpenShift documentation or contact Red Hat support.**