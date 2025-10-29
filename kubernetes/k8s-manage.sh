#!/bin/bash

# Kubernetes Management Script for AI RAG System

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

NAMESPACE="ai-rag"

# Show menu
show_menu() {
    echo ""
    echo -e "${BLUE}╔══════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║${NC}  🎯 AI RAG Kubernetes Management            ${BLUE}║${NC}"
    echo -e "${BLUE}╚══════════════════════════════════════════════╝${NC}"
    echo ""
    echo "1)  📊 Show status"
    echo "2)  🚀 Start/Deploy system"
    echo "3)  🛑 Stop system"
    echo "4)  🗑️  Delete deployment"
    echo "5)  📜 Show logs"
    echo "6)  🔌 Setup port forwarding"
    echo "7)  📥 Load models"
    echo "8)  🎯 Execute command in pod"
    echo "9)  📈 Show resource usage"
    echo "10) 🔄 Restart pods"
    echo "11) 📦 Scale deployment"
    echo "12) 💾 Backup data"
    echo "13) 🔍 Debug pod"
    echo "14) 🌐 Open dashboard"
    echo "15) 📝 Describe resources"
    echo "0)  ❌ Exit"
    echo ""
    echo -e "${BLUE}═══════════════════════════════════════════════${NC}"
}

# Check connection
check_connection() {
    if ! kubectl cluster-info &> /dev/null; then
        echo -e "${RED}❌ Not connected to cluster${NC}"
        echo "Start Minikube: minikube start"
        exit 1
    fi
}

# Show status
show_status() {
    echo -e "${BLUE}📊 System Status${NC}"
    echo "================"

    echo ""
    echo "Namespace: $NAMESPACE"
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

# Start system
start_system() {
    echo -e "${GREEN}🚀 Starting AI RAG system...${NC}"

    # Check if already deployed
    if kubectl get namespace $NAMESPACE &> /dev/null; then
        echo "System already deployed. Ensuring all pods are running..."
        kubectl scale deployment --all --replicas=1 -n $NAMESPACE
        kubectl scale statefulset --all --replicas=1 -n $NAMESPACE
    else
        echo "Deploying system..."
        ./k8s-deploy.sh
    fi
}

# Stop system
stop_system() {
    echo -e "${YELLOW}🛑 Stopping AI RAG system...${NC}"

    # Scale down deployments
    kubectl scale deployment --all --replicas=0 -n $NAMESPACE
    kubectl scale statefulset --all --replicas=0 -n $NAMESPACE

    # Kill port forwards
    pkill -f "kubectl port-forward" 2>/dev/null

    echo -e "${GREEN}✅ System stopped${NC}"
}

# Delete deployment
delete_deployment() {
    echo -e "${RED}🗑️ Deleting AI RAG deployment...${NC}"
    read -p "Are you sure? This will delete all resources and data! (yes/no): " confirm

    if [ "$confirm" = "yes" ]; then
        kubectl delete namespace $NAMESPACE
        echo -e "${GREEN}✅ Deployment deleted${NC}"
    else
        echo "Cancelled"
    fi
}

# Show logs
show_logs() {
    echo "Select pod to view logs:"

    # Get pod list
    pods=($(kubectl get pods -n $NAMESPACE -o jsonpath='{.items[*].metadata.name}'))

    if [ ${#pods[@]} -eq 0 ]; then
        echo -e "${RED}No pods found${NC}"
        return
    fi

    # Display pods
    for i in "${!pods[@]}"; do
        echo "$((i+1))) ${pods[$i]}"
    done
    echo "a) All pods"

    read -p "Select: " selection

    if [ "$selection" = "a" ]; then
        for pod in "${pods[@]}"; do
            echo ""
            echo "=== Logs for $pod ==="
            kubectl logs -n $NAMESPACE $pod --tail=50
        done
    else
        pod_index=$((selection-1))
        if [ $pod_index -ge 0 ] && [ $pod_index -lt ${#pods[@]} ]; then
            kubectl logs -n $NAMESPACE ${pods[$pod_index]} -f
        else
            echo "Invalid selection"
        fi
    fi
}

# Setup port forwarding
setup_port_forwarding() {
    echo -e "${BLUE}🔌 Setting up port forwarding...${NC}"

    # Kill existing
    pkill -f "kubectl port-forward" 2>/dev/null

    # Forward services
    kubectl port-forward -n $NAMESPACE service/open-webui 3000:8080 &
    kubectl port-forward -n $NAMESPACE service/ollama 11434:11434 &
    kubectl port-forward -n $NAMESPACE service/chromadb 8000:8000 &
    kubectl port-forward -n $NAMESPACE service/qdrant 6333:6333 &

    echo -e "${GREEN}✅ Port forwarding active${NC}"
    echo ""
    echo "Services available at:"
    echo "- Open WebUI: http://localhost:3000"
    echo "- Ollama: http://localhost:11434"
    echo "- ChromaDB: http://localhost:8000"
    echo "- Qdrant: http://localhost:6333"
}

# Load models
load_models() {
    echo -e "${BLUE}📥 Loading models...${NC}"

    # Get Ollama pod
    OLLAMA_POD=$(kubectl get pods -n $NAMESPACE -l app=ollama -o jsonpath='{.items[0].metadata.name}')

    if [ -z "$OLLAMA_POD" ]; then
        echo -e "${RED}Ollama pod not found${NC}"
        return
    fi

    echo "Available models:"
    echo "1) phi3:mini (2GB)"
    echo "2) llama3.2:latest (5GB)"
    echo "3) mistral:latest (5GB)"
    echo "4) codellama:7b (5GB)"
    echo "5) Custom model"

    read -p "Select model: " model_choice

    case $model_choice in
        1) model="phi3:mini" ;;
        2) model="llama3.2:latest" ;;
        3) model="mistral:latest" ;;
        4) model="codellama:7b" ;;
        5) read -p "Enter model name: " model ;;
        *) echo "Invalid choice"; return ;;
    esac

    echo "Loading $model..."
    kubectl exec -n $NAMESPACE $OLLAMA_POD -- ollama pull $model
}

# Execute command
exec_command() {
    echo "Select pod:"

    # Get pod list
    pods=($(kubectl get pods -n $NAMESPACE -o jsonpath='{.items[*].metadata.name}'))

    for i in "${!pods[@]}"; do
        echo "$((i+1))) ${pods[$i]}"
    done

    read -p "Select: " pod_selection
    pod_index=$((pod_selection-1))

    if [ $pod_index -ge 0 ] && [ $pod_index -lt ${#pods[@]} ]; then
        read -p "Enter command: " command
        kubectl exec -it -n $NAMESPACE ${pods[$pod_index]} -- $command
    else
        echo "Invalid selection"
    fi
}

# Show resource usage
show_resources() {
    echo -e "${BLUE}📈 Resource Usage${NC}"
    echo "=================="

    kubectl top nodes
    echo ""
    kubectl top pods -n $NAMESPACE
}

# Restart pods
restart_pods() {
    echo -e "${YELLOW}🔄 Restarting pods...${NC}"

    # Restart deployments
    kubectl rollout restart deployment --all -n $NAMESPACE
    kubectl rollout restart statefulset --all -n $NAMESPACE

    echo -e "${GREEN}✅ Restart initiated${NC}"

    # Wait for rollout
    kubectl rollout status deployment --all -n $NAMESPACE
}

# Scale deployment
scale_deployment() {
    echo "Select resource to scale:"
    echo "1) Open WebUI"
    echo "2) Ollama"

    read -p "Select: " resource_choice

    case $resource_choice in
        1) resource="deployment/open-webui" ;;
        2) resource="deployment/ollama" ;;
        *) echo "Invalid choice"; return ;;
    esac

    read -p "Number of replicas: " replicas

    kubectl scale $resource --replicas=$replicas -n $NAMESPACE
    echo -e "${GREEN}✅ Scaled to $replicas replicas${NC}"
}

# Backup data
backup_data() {
    echo -e "${BLUE}💾 Backing up data...${NC}"

    timestamp=$(date +%Y%m%d_%H%M%S)
    backup_dir="k8s-backup-$timestamp"
    mkdir -p $backup_dir

    # Export resources
    kubectl get all,pvc,configmap,secret,ingress -n $NAMESPACE -o yaml > $backup_dir/resources.yaml

    # Backup PVC data (requires additional setup)
    echo "Note: PVC data backup requires volume snapshots or manual export"

    echo -e "${GREEN}✅ Backup saved to $backup_dir${NC}"
}

# Debug pod
debug_pod() {
    echo "Select pod to debug:"

    # Get pod list
    pods=($(kubectl get pods -n $NAMESPACE -o jsonpath='{.items[*].metadata.name}'))

    for i in "${!pods[@]}"; do
        echo "$((i+1))) ${pods[$i]}"
    done

    read -p "Select: " pod_selection
    pod_index=$((pod_selection-1))

    if [ $pod_index -ge 0 ] && [ $pod_index -lt ${#pods[@]} ]; then
        echo ""
        echo "Pod details:"
        kubectl describe pod -n $NAMESPACE ${pods[$pod_index]}
        echo ""
        echo "Recent events:"
        kubectl get events -n $NAMESPACE --field-selector involvedObject.name=${pods[$pod_index]}
    else
        echo "Invalid selection"
    fi
}

# Open dashboard
open_dashboard() {
    echo -e "${BLUE}🌐 Opening Kubernetes dashboard...${NC}"
    minikube dashboard &
    echo "Dashboard opening in browser..."
}

# Describe resources
describe_resources() {
    echo "Select resource type:"
    echo "1) Pods"
    echo "2) Services"
    echo "3) Deployments"
    echo "4) StatefulSets"
    echo "5) PVCs"

    read -p "Select: " resource_type

    case $resource_type in
        1) type="pod" ;;
        2) type="service" ;;
        3) type="deployment" ;;
        4) type="statefulset" ;;
        5) type="pvc" ;;
        *) echo "Invalid choice"; return ;;
    esac

    kubectl describe $type -n $NAMESPACE
}

# Handle command line arguments
if [ $# -gt 0 ]; then
    case $1 in
        status) show_status; exit 0 ;;
        start) start_system; exit 0 ;;
        stop) stop_system; exit 0 ;;
        delete) delete_deployment; exit 0 ;;
        logs) show_logs; exit 0 ;;
        port-forward) setup_port_forwarding; exit 0 ;;
        *) echo "Unknown command: $1"; exit 1 ;;
    esac
fi

# Main loop
while true; do
    show_menu
    read -p "Select option: " choice

    check_connection

    case $choice in
        1) show_status ;;
        2) start_system ;;
        3) stop_system ;;
        4) delete_deployment ;;
        5) show_logs ;;
        6) setup_port_forwarding ;;
        7) load_models ;;
        8) exec_command ;;
        9) show_resources ;;
        10) restart_pods ;;
        11) scale_deployment ;;
        12) backup_data ;;
        13) debug_pod ;;
        14) open_dashboard ;;
        15) describe_resources ;;
        0) echo -e "${GREEN}Goodbye! 👋${NC}"; exit 0 ;;
        *) echo -e "${RED}Invalid option${NC}" ;;
    esac

    if [ "$choice" != "5" ] && [ "$choice" != "0" ]; then
        echo ""
        read -p "Press Enter to continue..."
    fi
done