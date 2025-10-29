#!/bin/bash

# Kubernetes Deployment Script for AI RAG System

echo "🚀 Deploying AI RAG System to Kubernetes"
echo "========================================="
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Variables
NAMESPACE="ai-rag"
MANIFESTS_DIR="./manifests"
HELM_CHART="./helm/ai-rag"

# Check prerequisites
check_prerequisites() {
    echo "📋 Checking prerequisites..."

    # Check kubectl
    if ! command -v kubectl &> /dev/null; then
        echo -e "${RED}❌ kubectl not found${NC}"
        echo "Please install kubectl first"
        exit 1
    fi

    # Check Minikube
    if ! command -v minikube &> /dev/null; then
        echo -e "${RED}❌ minikube not found${NC}"
        echo "Run: ./minikube-install.sh"
        exit 1
    fi

    # Check cluster connection
    if ! kubectl cluster-info &> /dev/null; then
        echo -e "${RED}❌ Not connected to cluster${NC}"
        echo "Start Minikube: minikube start"
        exit 1
    fi

    # Check if Minikube is running
    if ! minikube status | grep -q "Running"; then
        echo -e "${YELLOW}⚠️ Minikube not running${NC}"
        echo "Starting Minikube..."
        minikube start
    fi

    echo -e "${GREEN}✅ Prerequisites check passed${NC}"
}

# Deploy with kubectl
deploy_with_kubectl() {
    echo ""
    echo "📦 Deploying with kubectl..."

    # Create namespace
    echo "Creating namespace..."
    kubectl apply -f $MANIFESTS_DIR/namespace.yaml

    # Deploy services
    echo "Deploying Ollama..."
    kubectl apply -f $MANIFESTS_DIR/ollama-deployment.yaml

    echo "Deploying ChromaDB..."
    kubectl apply -f $MANIFESTS_DIR/chromadb-deployment.yaml

    echo "Deploying Qdrant..."
    kubectl apply -f $MANIFESTS_DIR/qdrant-deployment.yaml

    echo "Deploying Open WebUI..."
    kubectl apply -f $MANIFESTS_DIR/open-webui-deployment.yaml

    echo "Creating Ingress..."
    kubectl apply -f $MANIFESTS_DIR/ingress.yaml

    echo -e "${GREEN}✅ Deployment complete${NC}"
}

# Deploy with Helm
deploy_with_helm() {
    echo ""
    echo "📦 Deploying with Helm..."

    # Check if Helm is installed
    if ! command -v helm &> /dev/null; then
        echo -e "${YELLOW}⚠️ Helm not installed, using kubectl instead${NC}"
        deploy_with_kubectl
        return
    fi

    # Create namespace
    kubectl create namespace $NAMESPACE --dry-run=client -o yaml | kubectl apply -f -

    # Install or upgrade Helm chart
    helm upgrade --install ai-rag $HELM_CHART \
        --namespace $NAMESPACE \
        --create-namespace \
        --wait \
        --timeout 10m

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Helm deployment complete${NC}"
    else
        echo -e "${RED}❌ Helm deployment failed${NC}"
        exit 1
    fi
}

# Wait for pods to be ready
wait_for_pods() {
    echo ""
    echo "⏳ Waiting for pods to be ready..."

    # Wait for all pods in namespace to be ready
    kubectl wait --for=condition=ready pod \
        --all \
        --namespace=$NAMESPACE \
        --timeout=300s

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ All pods are ready${NC}"
    else
        echo -e "${YELLOW}⚠️ Some pods may not be ready${NC}"
    fi
}

# Load models into Ollama
load_models() {
    echo ""
    echo "📥 Loading models into Ollama..."

    # Get Ollama pod name
    OLLAMA_POD=$(kubectl get pods -n $NAMESPACE -l app=ollama -o jsonpath='{.items[0].metadata.name}')

    if [ -z "$OLLAMA_POD" ]; then
        echo -e "${RED}❌ Ollama pod not found${NC}"
        return 1
    fi

    # Load models
    models=("phi3:mini" "llama3.2:latest" "nomic-embed-text:latest")

    for model in "${models[@]}"; do
        echo "Loading $model..."
        kubectl exec -n $NAMESPACE $OLLAMA_POD -- ollama pull $model &
    done

    echo -e "${YELLOW}Models loading in background...${NC}"
}

# Setup port forwarding
setup_port_forwarding() {
    echo ""
    echo "🔌 Setting up port forwarding..."

    # Kill existing port-forwards
    pkill -f "kubectl port-forward" 2>/dev/null

    # Forward Open WebUI
    echo "Forwarding Open WebUI to localhost:3000..."
    kubectl port-forward -n $NAMESPACE service/open-webui 3000:8080 &

    # Forward Ollama
    echo "Forwarding Ollama to localhost:11434..."
    kubectl port-forward -n $NAMESPACE service/ollama 11434:11434 &

    # Forward ChromaDB
    echo "Forwarding ChromaDB to localhost:8000..."
    kubectl port-forward -n $NAMESPACE service/chromadb 8000:8000 &

    # Forward Qdrant
    echo "Forwarding Qdrant to localhost:6333..."
    kubectl port-forward -n $NAMESPACE service/qdrant 6333:6333 &

    echo -e "${GREEN}✅ Port forwarding setup complete${NC}"
}

# Get service URLs
get_service_urls() {
    echo ""
    echo "📊 Service Information"
    echo "====================="

    # Get Minikube IP
    MINIKUBE_IP=$(minikube ip)

    # Get NodePort for Open WebUI
    WEBUI_PORT=$(kubectl get service open-webui -n $NAMESPACE -o jsonpath='{.spec.ports[0].nodePort}')

    echo ""
    echo "🌐 Access URLs:"
    echo ""
    echo "Option 1 - Via NodePort (Direct):"
    echo "  Open WebUI: http://${MINIKUBE_IP}:${WEBUI_PORT}"
    echo ""
    echo "Option 2 - Via Port Forwarding (Localhost):"
    echo "  Open WebUI: http://localhost:3000"
    echo "  Ollama API: http://localhost:11434"
    echo "  ChromaDB: http://localhost:8000"
    echo "  Qdrant: http://localhost:6333"
    echo ""
    echo "Option 3 - Via Minikube Service:"
    echo "  Run: minikube service open-webui -n ai-rag"
    echo ""
    echo "Option 4 - Via Ingress (if configured):"
    echo "  Add to /etc/hosts: ${MINIKUBE_IP} ai-rag.local"
    echo "  Access: http://ai-rag.local"
}

# Show cluster status
show_status() {
    echo ""
    echo "📋 Cluster Status"
    echo "================"

    echo ""
    echo "Pods:"
    kubectl get pods -n $NAMESPACE

    echo ""
    echo "Services:"
    kubectl get services -n $NAMESPACE

    echo ""
    echo "PVCs:"
    kubectl get pvc -n $NAMESPACE

    echo ""
    echo "Ingress:"
    kubectl get ingress -n $NAMESPACE
}

# Deployment menu
deployment_menu() {
    echo ""
    echo "Select deployment method:"
    echo "1) Deploy with kubectl (manifests)"
    echo "2) Deploy with Helm chart"
    echo "3) Quick deploy (kubectl + auto-setup)"

    read -p "Choice (1-3): " choice

    case $choice in
        1)
            deploy_with_kubectl
            ;;
        2)
            deploy_with_helm
            ;;
        3)
            deploy_with_kubectl
            wait_for_pods
            load_models
            setup_port_forwarding
            ;;
        *)
            echo "Invalid choice"
            exit 1
            ;;
    esac
}

# Main deployment
main() {
    echo -e "${BLUE}Deploying AI RAG System to Kubernetes${NC}"

    # Check prerequisites
    check_prerequisites

    # Deployment
    deployment_menu

    # Wait for pods
    wait_for_pods

    # Show status
    show_status

    # Get URLs
    get_service_urls

    echo ""
    echo "=========================================="
    echo -e "${GREEN}✅ Deployment successful!${NC}"
    echo "=========================================="
    echo ""
    echo "Next steps:"
    echo "1. Access Open WebUI at the URLs shown above"
    echo "2. Load models: kubectl exec -n ai-rag <ollama-pod> -- ollama pull <model>"
    echo "3. Monitor: kubectl get pods -n ai-rag --watch"
    echo "4. Logs: kubectl logs -n ai-rag <pod-name>"
    echo ""
    echo "Management commands:"
    echo "- Status: ./k8s-manage.sh status"
    echo "- Stop: ./k8s-manage.sh stop"
    echo "- Delete: ./k8s-manage.sh delete"
    echo "- Logs: ./k8s-manage.sh logs"
}

# Run main
main